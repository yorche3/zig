//! efficient_sort — ordenamientos por comparación y estructuras de heap y árbol
//! rojo-negro.
//!
//! Especificación: 08_Efficient_Sort
//!
//! Contrato: las cuatro operaciones reciben `?*std.ArrayList(i32)` (o
//! `?*const`) y devuelven `null` cuando la entrada es `null` (ausencia),
//! distinta de una lista vacía presente. `quickSort` y `heapSort` ordenan en
//! sitio y devuelven el mismo puntero; `mergeSort` y `redBlackTreeSort`
//! devuelven una lista nueva del llamador sin tocar la entrada.
//!
//! Adaptaciones declaradas:
//!   - **Ausencia**: `null` sobre el puntero al `ArrayList`, la forma nativa de
//!     Zig; el contrato la usa porque una lista vacía no distingue ausencia.
//!   - **Memoria**: Zig no tiene recolector. `mergeSort` y `redBlackTreeSort`
//!     reciben el `Allocator` y el llamador libera la salida; el árbol guarda
//!     su `Allocator` y lo usa `rbFree` para liberar nodos y raíz, y
//!     `rbToSequence` para construir la salida (`deinit` con el mismo
//!     allocator).
//!   - **Heap plano**: el montículo vive en el slice `items` de la lista; los
//!     hijos de `i` son `2 * i + 1` y `2 * i + 2`, sin nodos auxiliares.
//!   - **Árbol**: `RedBlackNode` es el nodo propio (clave, contador, color e
//!     hijos) y `RedBlackTree` guarda la raíz y el allocator. LLRB 2-3 sin
//!     enlace al padre: `count` conserva los duplicados y ninguna inserción deja
//!     un enlace rojo inclinado a la derecha.
//!   - **Comparaciones**: `<`, `>` e igualdad sobre `i32`; sin restas de claves.
//!
//! Indicadores de fallo (valores representables, sin pánicos):
//!   - **null**: las cuatro operaciones con entrada ausente; `heapBuild` y
//!     `siftDown` con lista ausente; `siftDown` con `root >= active` o
//!     `active > items.len` (sin mutar la lista); `rbInsert`, `rbEmpty` y
//!     `rbToSequence` si falla una reserva (o con árbol ausente);
//!     `rbRoot`/`rbLeft`/`rbRight` devuelven `null` cuando el enlace no existe.

const std = @import("std");
const Allocator = std.mem.Allocator;

const Color = enum { red, black };

pub const RedBlackNode = struct {
    key: i32,
    count: usize,
    color: Color,
    left: ?*RedBlackNode,
    right: ?*RedBlackNode,
};

pub const RedBlackTree = struct {
    root: ?*RedBlackNode,
    allocator: Allocator,
};

// --- Quick Sort ----------------------------------------------------------

fn swapValues(items: []i32, i: usize, j: usize) void {
    const temp = items[i];
    items[i] = items[j];
    items[j] = temp;
}

/// Hoare con pivote en el índice central. Devuelve una frontera `j` con
/// `low <= j < high`: no es la posición final del pivote.
fn partition(items: []i32, low: usize, high: usize) usize {
    const pivot = items[low + (high - low) / 2];
    var i = low;
    var j = high;
    while (true) {
        while (i < high and items[i] < pivot) {
            i += 1;
        }
        while (j > low and items[j] > pivot) {
            j -= 1;
        }
        if (i >= j) {
            return j;
        }
        swapValues(items, i, j);
        i += 1;
        j -= 1;
    }
}

/// Recurre sobre la partición menor e itera la mayor: la pila queda acotada por
/// O(log n) aunque la partición sea muy desequilibrada.
fn quickSortRange(items: []i32, low: usize, high: usize) void {
    var lo = low;
    var hi = high;
    while (lo < hi) {
        const p = partition(items, lo, hi);
        if (p - lo < hi - p - 1) {
            quickSortRange(items, lo, p);
            lo = p + 1;
        } else {
            quickSortRange(items, p + 1, hi);
            hi = p;
        }
    }
}

/// Sorts in place and returns the original list; null represents absence.
pub fn quickSort(list: ?*std.ArrayList(i32)) ?*std.ArrayList(i32) {
    const target = list orelse return null;
    const items = target.items;
    if (items.len > 1) {
        quickSortRange(items, 0, items.len - 1);
    }
    return target;
}

// --- Merge Sort ----------------------------------------------------------

/// Fusión manual estable: en caso de empate gana la cabeza izquierda.
fn merge(left: []const i32, right: []const i32, out: []i32) void {
    var i: usize = 0;
    var j: usize = 0;
    var k: usize = 0;
    while (i < left.len and j < right.len) {
        if (left[i] <= right[j]) {
            out[k] = left[i];
            i += 1;
        } else {
            out[k] = right[j];
            j += 1;
        }
        k += 1;
    }
    while (i < left.len) {
        out[k] = left[i];
        i += 1;
        k += 1;
    }
    while (j < right.len) {
        out[k] = right[j];
        j += 1;
        k += 1;
    }
}

/// Divide por mitades y fusiona; `buffer` tiene la misma longitud que `items`.
fn mergeSortRange(items: []i32, buffer: []i32) void {
    if (items.len <= 1) {
        return;
    }
    const mid = items.len / 2;
    mergeSortRange(items[0..mid], buffer[0..mid]);
    mergeSortRange(items[mid..], buffer[mid..]);
    merge(items[0..mid], items[mid..], buffer[0..items.len]);
    @memcpy(items, buffer[0..items.len]);
}

/// Returns a new list owned by the caller, who must deinit it with allocator.
/// Null represents absent input or allocation failure.
pub fn mergeSort(allocator: Allocator, list: ?*const std.ArrayList(i32)) ?std.ArrayList(i32) {
    const input = list orelse return null;
    const values = input.items;
    const work = allocator.dupe(i32, values) catch return null;
    defer allocator.free(work);
    const buffer = allocator.alloc(i32, values.len) catch return null;
    defer allocator.free(buffer);
    mergeSortRange(work, buffer);
    var result: std.ArrayList(i32) = .empty;
    result.appendSlice(allocator, work) catch {
        result.deinit(allocator);
        return null;
    };
    return result;
}

// --- Heap Sort -----------------------------------------------------------

/// Restaura el max-heap sobre el prefijo [0, n) descendiendo desde `root`.
/// Precondición: 0 <= root < n <= items.len.
fn siftDownRange(items: []i32, n: usize, root: usize) void {
    const half = n / 2;
    var current = root;
    while (current < half) {
        var largest = current;
        const left = 2 * current + 1;
        const right = left + 1;
        if (items[left] > items[largest]) {
            largest = left;
        }
        if (right < n and items[right] > items[largest]) {
            largest = right;
        }
        if (largest == current) {
            break;
        }
        swapValues(items, current, largest);
        current = largest;
    }
}

/// Construcción bottom-up del max-heap plano: O(n).
fn heapBuildRange(items: []i32) void {
    var i = items.len / 2;
    while (i > 0) {
        i -= 1;
        siftDownRange(items, items.len, i);
    }
}

/// Sorts in place and returns the original list; null represents absence.
pub fn heapSort(list: ?*std.ArrayList(i32)) ?*std.ArrayList(i32) {
    const target = list orelse return null;
    const items = target.items;
    const n = items.len;
    if (n > 1) {
        heapBuildRange(items);
        var last = n - 1;
        while (last > 0) {
            swapValues(items, 0, last);
            siftDownRange(items, last, 0);
            last -= 1;
        }
    }
    return target;
}

/// Test surface: builds a heap in place and returns the list, or null if absent.
pub fn heapBuild(list: ?*std.ArrayList(i32)) ?*std.ArrayList(i32) {
    const target = list orelse return null;
    heapBuildRange(target.items);
    return target;
}

/// Test surface: requires root < active <= list length; invalid calls return null.
pub fn siftDown(list: ?*std.ArrayList(i32), active: usize, root: usize) ?*std.ArrayList(i32) {
    const target = list orelse return null;
    if (root >= active or active > target.items.len) {
        return null;
    }
    siftDownRange(target.items, active, root);
    return target;
}

// --- Árbol rojo-negro LLRB (2-3) -----------------------------------------

fn isRed(node: ?*const RedBlackNode) bool {
    const current = node orelse return false;
    return current.color == .red;
}

fn flip(color: Color) Color {
    return if (color == .red) .black else .red;
}

/// Rotación izquierda: el hijo derecho asciende, hereda el color del nodo que
/// baja y el que baja queda rojo.
fn rotateLeft(node: *RedBlackNode) *RedBlackNode {
    const child = node.right orelse return node;
    node.right = child.left;
    child.left = node;
    child.color = node.color;
    node.color = .red;
    return child;
}

fn rotateRight(node: *RedBlackNode) *RedBlackNode {
    const child = node.left orelse return node;
    node.left = child.right;
    child.right = node;
    child.color = node.color;
    node.color = .red;
    return child;
}

fn flipColors(node: *RedBlackNode) void {
    node.color = flip(node.color);
    if (node.left) |left| {
        left.color = flip(left.color);
    }
    if (node.right) |right| {
        right.color = flip(right.color);
    }
}

/// Inserción LLRB 2-3 de referencia, sin enlaces al padre. Devuelve la raíz del
/// subárbol, que puede quedar roja: ennegrecerla es tarea de rbInsert. Solo
/// devuelve `null` si falla la reserva del nodo hoja, y en ese caso no se ha
/// reservado ningún nodo.
fn insertNode(allocator: Allocator, node: ?*RedBlackNode, value: i32) ?*RedBlackNode {
    const current = node orelse {
        const fresh = allocator.create(RedBlackNode) catch return null;
        fresh.* = .{ .key = value, .count = 1, .color = .red, .left = null, .right = null };
        return fresh;
    };
    if (value < current.key) {
        current.left = insertNode(allocator, current.left, value) orelse return null;
    } else if (value > current.key) {
        current.right = insertNode(allocator, current.right, value) orelse return null;
    } else {
        current.count += 1;
    }
    var root = current;
    if (isRed(root.right) and !isRed(root.left)) {
        root = rotateLeft(root);
    }
    if (isRed(root.left)) {
        if (root.left) |left| {
            if (isRed(left.left)) {
                root = rotateRight(root);
            }
        }
    }
    if (isRed(root.left) and isRed(root.right)) {
        flipColors(root);
    }
    return root;
}

/// Emisión in-order: cada clave se emite `count` veces.
fn appendInOrder(
    allocator: Allocator,
    node: ?*const RedBlackNode,
    out: *std.ArrayList(i32),
) !void {
    const current = node orelse return;
    try appendInOrder(allocator, current.left, out);
    var i: usize = 0;
    while (i < current.count) : (i += 1) {
        try out.append(allocator, current.key);
    }
    try appendInOrder(allocator, current.right, out);
}

fn freeNodes(allocator: Allocator, node: ?*RedBlackNode) void {
    const current = node orelse return;
    freeNodes(allocator, current.left);
    freeNodes(allocator, current.right);
    allocator.destroy(current);
}

/// Test surface: the allocator owns the tree and its nodes until rbFree.
pub fn rbEmpty(allocator: Allocator) ?*RedBlackTree {
    const tree = allocator.create(RedBlackTree) catch return null;
    tree.* = .{ .root = null, .allocator = allocator };
    return tree;
}

/// Test surface: inserts and repairs the tree; null indicates allocation failure.
pub fn rbInsert(tree: *RedBlackTree, value: i32) ?*RedBlackTree {
    const root = insertNode(tree.allocator, tree.root, value) orelse return null;
    root.color = .black;
    tree.root = root;
    return tree;
}

/// Test surface: the caller must deinit the returned list with the tree allocator.
pub fn rbToSequence(tree: *const RedBlackTree) ?std.ArrayList(i32) {
    var result: std.ArrayList(i32) = .empty;
    appendInOrder(tree.allocator, tree.root, &result) catch {
        result.deinit(tree.allocator);
        return null;
    };
    return result;
}

/// Libera los nodos y la raíz con el allocator que guarda el árbol.
pub fn rbFree(tree: *RedBlackTree) void {
    const allocator = tree.allocator;
    freeNodes(allocator, tree.root);
    allocator.destroy(tree);
}

pub fn rbRoot(tree: *const RedBlackTree) ?*const RedBlackNode {
    return tree.root;
}

pub fn rbKey(node: *const RedBlackNode) i32 {
    return node.key;
}

pub fn rbCount(node: *const RedBlackNode) usize {
    return node.count;
}

pub fn rbIsRed(node: *const RedBlackNode) bool {
    return node.color == .red;
}

pub fn rbLeft(node: *const RedBlackNode) ?*const RedBlackNode {
    return node.left;
}

pub fn rbRight(node: *const RedBlackNode) ?*const RedBlackNode {
    return node.right;
}

/// Returns a new list owned by the caller, who must deinit it with allocator.
/// Null represents absent input or allocation failure.
pub fn redBlackTreeSort(allocator: Allocator, list: ?*const std.ArrayList(i32)) ?std.ArrayList(i32) {
    const input = list orelse return null;
    const tree = rbEmpty(allocator) orelse return null;
    defer rbFree(tree);
    for (input.items) |value| {
        if (rbInsert(tree, value) == null) {
            return null;
        }
    }
    return rbToSequence(tree);
}
