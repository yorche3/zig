# Efficient Sort — Zig

Implementación de la especificación [08_Efficient_Sort](../../../../docs/core/algorithms/08_Efficient_Sort.md) en **Zig**, con layout tipo librería (`src/` + `test/`), el gestor de construcción `build.zig` y el framework de pruebas integrado (`std.testing` + `zig build test --summary all`).

Define un nodo propio `RedBlackNode` y un árbol `RedBlackTree`, y cuatro operaciones de ordenamiento sobre enteros `i32`: `quickSort` y `heapSort` ordenan en sitio y devuelven el mismo puntero; `mergeSort` y `redBlackTreeSort` no tocan la entrada y devuelven un `std.ArrayList(i32)` nuevo del llamador. Ninguna operación delega en `std.sort` ni en una estructura de biblioteca.

Implementation of the [08_Efficient_Sort](../../../../docs/core/algorithms/08_Efficient_Sort.md) specification in **Zig**, using a library-style layout (`src/` + `test/`), the `build.zig` build manager, and the built-in test framework (`std.testing` + `zig build test --summary all`).

It declares an own `RedBlackNode` type and a `RedBlackTree`, plus four integer `i32` sorting operations: `quickSort` and `heapSort` sort in place and return the same pointer; `mergeSort` and `redBlackTreeSort` leave the input untouched and return a new caller-owned `std.ArrayList(i32)`. No operation delegates to `std.sort` or to a library structure.

---

## 📂 Archivos y estructura / Files & Structure

| Archivo / Directory | Propósito / Purpose |
|---|---|
| [`build.zig`](build.zig) | Declara el módulo `efficient_sort`, lo publica como librería estática y registra el paso `test` que importa el módulo desde la suite. / Declares the `efficient_sort` module, publishes it as a static library, and registers the `test` step that imports the module into the suite. |
| [`build.zig.zon`](build.zig.zon) | Manifiesto del paquete: `name = .efficient_sort`, `fingerprint = 0x4827d74d799b05a1`, `minimum_zig_version = "0.17.1"` y ninguna dependencia externa. / Package manifest: `name = .efficient_sort`, `fingerprint = 0x4827d74d799b05a1`, `minimum_zig_version = "0.17.1"`, and no external dependencies. |
| [`src/efficient_sort.zig`](src/efficient_sort.zig) | `quickSort`, `mergeSort`, `heapSort`, `redBlackTreeSort`, `RedBlackNode`, `RedBlackTree` y la superficie de prueba Vía B (`heapBuild`, `siftDown`, `rbEmpty`, `rbInsert`, `rbToSequence`, `rbFree`, `rbRoot`, `rbKey`, `rbCount`, `rbIsRed`, `rbLeft`, `rbRight`). / The four sorts, the node and tree types, and the Path B test surface. |
| [`test/efficient_sort_test.zig`](test/efficient_sort_test.zig) | Suite integrada: 9 tests con las 11 filas de casos de la especificación, las invariantes de heap y de árbol, y la ausencia. / Integrated suite: 9 tests covering the specification's 11 case rows, the heap and tree invariants, and absence. |
| [`.gitignore`](.gitignore) | Ignora cachés (`zig-out/`, `.zig-cache/`, `zig-cache/`), el binario suelto `efficient_sort` y artefactos nativos (`*.o`, `*.a`, `*.so`, `*.dll`). / Ignores caches, the stray `efficient_sort` binary, and native artifacts. |
| `README.md` | Este documento. / This document. |

**Estructura de directorios / Directory structure:**

```text
efficient_sort/
├── build.zig
├── build.zig.zon
├── src/
│   └── efficient_sort.zig        # 4 ordenamientos + RedBlackNode/RedBlackTree
├── test/
│   └── efficient_sort_test.zig   # 9 tests × 11 casos + invariantes
├── .gitignore
└── README.md
```

> **Nota de desviación / Deviation note:** La especificación propone `src/efficient_sort.ext`, `test/efficient_sort_test.ext` y `test/run_tests.ext` bajo `core/algorithms/efficient_sort/`. Se conservan las dos primeras rutas con la extensión `.zig` y **no se añade** `run_tests.zig`: el runner es el paso `test` de `build.zig` (`zig build test --summary all`), como en los demás módulos tipo librería del repositorio Zig. Además, `zig build` se ejecuta con el directorio del módulo como raíz, porque cada módulo es un paquete independiente y el `zig/` superior no tiene `build.zig`.
>
> **Deviation note:** The specification proposes `src/efficient_sort.ext`, `test/efficient_sort_test.ext`, and `test/run_tests.ext` under `core/algorithms/efficient_sort/`. The first two paths are kept with the `.zig` extension and `run_tests.zig` is **not** added: the runner is `build.zig`'s `test` step (`zig build test --summary all`), as in the other library-style modules of the Zig repository. In addition, `zig build` runs with the module directory as root, because every module is an independent package and the parent `zig/` directory has no `build.zig`.

---

## 🛠️ Enfoque y construcción / Approach & Build

**ES:** El módulo se creó como paquete Zig con la forma que ya usan [`data_structures_basics/`](../data_structures_basics/README.md) y [`foundations/numbers/`](../../foundations/numbers/README.md): producción en `src/`, suite en `test/`, `build.zig` como orquestador y ninguna dependencia. El commit de creación aportó el juego de archivos de `zig init` (`build.zig`, `build.zig.zon`, `src/main.zig`, `src/root.zig`); el andamiaje eliminó `main.zig`/`root.zig`, añadió `.gitignore`, `src/efficient_sort.zig` y `test/efficient_sort_test.zig`, y dejó `build.zig` mínimo. Después se definió el contrato (tipos, firmas y superficie de prueba) y por último la suite y la implementación, en commits separados.

**EN:** The module was created as a Zig package with the shape already used by [`data_structures_basics/`](../data_structures_basics/README.md) and [`foundations/numbers/`](../../foundations/numbers/README.md): production under `src/`, suite under `test/`, `build.zig` as orchestrator, and no dependencies. The creation commit brought the `zig init` file set (`build.zig`, `build.zig.zon`, `src/main.zig`, `src/root.zig`); the scaffold removed `main.zig`/`root.zig`, added `.gitignore`, `src/efficient_sort.zig`, and `test/efficient_sort_test.zig`, and left a minimal `build.zig`. The contract (types, signatures, test surface) was defined next, then the suite, and finally the implementation, in separate commits.

### Inicialización / Initialization

```bash
cd zig/core/algorithms/efficient_sort
zig init
```

Después se eliminan `src/main.zig` y `src/root.zig` y se escriben el módulo, la suite y el `build.zig` definitivo (módulo creado con `b.createModule`, librería publicada con `b.addLibrary` y tests enlazados con `test_module.addImport("efficient_sort", efficient_sort_module)`).

Then `src/main.zig` and `src/root.zig` are removed, and the module, the suite, and the final `build.zig` are written (module created with `b.createModule`, library published with `b.addLibrary`, and tests linked through `test_module.addImport("efficient_sort", efficient_sort_module)`).

## 📄 Configuración clave / Key Configuration

| Elemento / Item | Valor real / Actual value | Efecto / Effect |
|---|---|---|
| `minimum_zig_version` | `"0.17.1"` | Fija la versión mínima del compilador con la que se verificó el módulo. / Pins the minimum compiler version the module was verified with. |
| `name` / `fingerprint` | `.efficient_sort` / `0x4827d74d799b05a1` | Identidad del paquete; el fingerprint no cambia. / Package identity; the fingerprint never changes. |
| `dependencies` | Vacío / Empty | Sin dependencias externas ni pasos de *fetch*. / No external dependencies and no fetch step. |
| `.paths` | `build.zig`, `build.zig.zon`, `src` | Contenido que entra en el hash del paquete (la suite no se publica). / Content included in the package hash (the suite is not published). |
| `b.addLibrary(linkage = .static)` | Librería estática `efficient_sort` | `zig build` instala `zig-out/lib/libefficient_sort.a`. / `zig build` installs `zig-out/lib/libefficient_sort.a`. |
| `b.step("test")` | `test` | `zig build test` compila y ejecuta la suite; el código de salida propaga el fallo. / Compiles and runs the suite; the exit code propagates failures. |
| `std.ArrayList(i32)` | `std.ArrayList` de Zig 0.17.1 | La API es explícita en el allocator: `append(allocator, x)`, `appendSlice(allocator, s)`, `deinit(allocator)`. / Allocator-explicit API. |

## 🚀 Compilación y ejecución / Build & Run

```bash
cd zig/core/algorithms/efficient_sort
zig build                     # compila / builds the static library
zig build test --summary all  # ejecuta la suite / runs the suite
zig fmt --check src test build.zig  # verifica formato / format check
```

**Salida real / Actual output:**

```text
$ zig version
0.17.1

$ rm -rf .zig-cache zig-out && zig build --summary all
Build Summary: 3/3 steps succeeded
install success
+- install efficient_sort success
   +- compile lib efficient_sort debug native success 81ms MaxRSS:90M

$ zig build test --summary all
Build Summary: 3/3 steps succeeded; 9/9 tests passed
test success
+- run test 9 pass (9 total) 8ms MaxRSS:4M
   +- compile test debug native success 540ms MaxRSS:151M

$ zig build test -Doptimize=ReleaseSafe --summary all
Build Summary: 3/3 steps succeeded; 9/9 tests passed
test success
+- run test 9 pass (9 total) 1ms MaxRSS:1M
   +- compile test safe native success 11s MaxRSS:481M

$ zig fmt --check src test build.zig
(sin salida / no output)
```

**ES:** La salida corresponde a la última ejecución real sobre una caché vacía. El acta de evidencia del sprint está en [`docs/evidence/algorithms/efficient_sort/zig.md`](https://github.com/yorche3/programming_languages/blob/main/docs/evidence/algorithms/efficient_sort/zig.md); su veredicto figura en _Limitaciones conocidas_ con la causa medida.

**EN:** The output is from the last real run on an empty cache. The sprint evidence record lives at [`docs/evidence/algorithms/efficient_sort/zig.md`](https://github.com/yorche3/programming_languages/blob/main/docs/evidence/algorithms/efficient_sort/zig.md); its verdict is discussed under _Known limitations_ with the measured cause.

## 🧠 Algoritmos y operaciones / Algorithms & Operations

| Operación / Operation | Entrada → salida / Input → output | Complejidad / Complexity | Notas / Notes |
|---|---|---|---|
| [`quickSort`](src/efficient_sort.zig#L101) | `?*std.ArrayList(i32)` → `?*std.ArrayList(i32)` | `O(n log n)` esperado, `O(n²)` en el peor caso; `O(log n)` de pila | **En sitio / In place**: devuelve el mismo puntero; Hoare con pivote en el índice central; recurre la partición menor e itera la mayor. / Returns the same pointer; Hoare partition with middle pivot, recursing on the smaller side only. |
| [`mergeSort`](src/efficient_sort.zig#L153) | `Allocator, ?*const std.ArrayList(i32)` → `?std.ArrayList(i32)` | `O(n log n)` en todos los casos; `O(n)` de espacio auxiliar | **Propiedad / Ownership**: copia `dupe`, buffer de `n` y lista nueva que el llamador libera; fusión estable y top-down. / Copies with `dupe`, an `n`-long buffer and a new caller-owned list; stable top-down merge. |
| [`heapSort`](src/efficient_sort.zig#L204) | `?*std.ArrayList(i32)` → `?*std.ArrayList(i32)` | `O(n log n)`; `O(1)` de espacio auxiliar | **En sitio / In place**: max-heap plano sobre el slice; construcción bottom-up `O(n)`; descenso iterativo con guarda `current < n / 2`. / Flat max-heap over the slice, bottom-up build, iterative descent guarded by `current < n / 2`. |
| [`redBlackTreeSort`](src/efficient_sort.zig#L392) | `Allocator, ?*const std.ArrayList(i32)` → `?std.ArrayList(i32)` | `O(n log n)`; `O(n)` de nodos | **Propiedad / Ownership**: LLRB 2-3 con nodo propio; el árbol se libera con `rbFree` y la salida la libera el llamador; emisión in-order. / LLRB 2-3 with an own node; the tree is freed with `rbFree` and the caller frees the output; in-order emission. |
| [`heapBuild`](src/efficient_sort.zig#L221) | `?*std.ArrayList(i32)` → `?*std.ArrayList(i32)` | `O(n)` | Superficie de prueba: construye el heap sin ordenar y devuelve la lista. / Test surface: builds the heap without sorting and returns the list. |
| [`siftDown`](src/efficient_sort.zig#L228) | `?*std.ArrayList(i32)`, `active`, `root` → `?*std.ArrayList(i32)` | `O(log n)` | Superficie de prueba: restaura el heap en `[0, active)`; rechaza `root >= active` y `active > len` sin mutar. / Restores the heap on `[0, active)`; rejects invalid ranges without mutating. |
| [`rbEmpty`](src/efficient_sort.zig#L335) / [`rbInsert`](src/efficient_sort.zig#L342) / [`rbToSequence`](src/efficient_sort.zig#L350) / [`rbFree`](src/efficient_sort.zig#L360) | `Allocator` / `*RedBlackTree` → árbol o secuencia | `O(1)` / `O(log n)` / `O(n)` / `O(n)` | Superficie de prueba: árbol vacío, inserción con reparación, emisión in-order y liberación de nodos. / Test surface: empty tree, insertion with repair, in-order emission and node release. |
| [`rbRoot`](src/efficient_sort.zig#L366), [`rbKey`](src/efficient_sort.zig#L370), [`rbCount`](src/efficient_sort.zig#L374), [`rbIsRed`](src/efficient_sort.zig#L378), [`rbLeft`](src/efficient_sort.zig#L382), [`rbRight`](src/efficient_sort.zig#L386) | `nodo` → escalar / enlace | `O(1)` | Inspectores de solo lectura sobre nodos, colores y contadores. / Read-only inspectors over nodes, colors, and counts. |

### Quick Sort: separar antes de ordenar / Separate before sorting

**ES:** La idea es elegir un pivote y **partir** la lista en dos zonas —menores o iguales a un lado, mayores al otro— de modo que ordenar cada zona por separado ordene el todo, sin comparar entre zonas. Los pasos son: (1) `partition` recorre desde los dos extremos intercambiando los pares mal colocados y **devuelve una frontera `j` con `low <= j < high`**, que no es la posición final del pivote; (2) `quickSortRange` recurre sobre el tramo menor e itera sobre el mayor. El invariante que sostiene la corrección es que, tras `partition`, todo elemento de `[low, j]` es `<=` todo elemento de `[j+1, high]`; por eso las dos llamadas recursivas son independientes. Termina porque cada llamada reduce el tramo al menos en un elemento (`lo < hi`) y la frontera está estrictamente entre `lo` y `hi`. El coste esperado es `O(n log n)` con particiones equilibradas; el peor caso cuadrático aparece con particiones de un solo elemento, y la recursión sobre el lado menor acota la pila en `O(log n)` incluso entonces.

**EN:** The idea is to pick a pivot and **split** the list into two zones —smaller-or-equal on one side, larger on the other— so that sorting each zone separately sorts the whole, without cross-zone comparisons. The steps are: (1) `partition` sweeps from both ends, swapping misplaced pairs, and **returns a boundary `j` with `low <= j < high`**, which is not the pivot's final position; (2) `quickSortRange` recurses on the smaller side and iterates on the larger one. The invariant behind correctness is that after `partition` every element of `[low, j]` is `<=` every element of `[j+1, high]`, which is why the two recursive calls are independent. It terminates because each call shrinks the range by at least one element (`lo < hi`) and the boundary lies strictly between `lo` and `hi`. Expected cost is `O(n log n)` with balanced partitions; the quadratic worst case appears with single-element partitions, and recursing on the smaller side keeps the stack within `O(log n)` even then.

**Ejemplo razonado / Worked example** — `[2, 3, 1]` (`low = 0`, `high = 2`, pivote `items[1] = 3`, `partition` en [`src/efficient_sort.zig:63`](src/efficient_sort.zig#L63)):

```text
i=0 j=2  items[0]=2 < 3 -> i=1;  items[2]=1 > 3? no  -> i=1 < j=2: swap(1,2) -> [2, 1, 3]; i=2, j=1
i=2 j=1  i >= j -> return 1
```

La frontera devuelta es `p = 1`: `[2, 1]` a la izquierda y `[3]` a la derecha. `quickSortRange` compara `p - lo = 1` con `hi - p - 1 = 0`, recurre sobre `[3]` y deja `hi = p = 1`: la segunda iteración particiona `[2, 1]`, intercambia y termina con `[1, 2, 3]`. La guarda `items.len > 1` de [`quickSort`](src/efficient_sort.zig#L101) evita entrar con listas vacías o de un elemento, y por eso `high = items.len - 1` nunca se calcula para `len == 0`.

The returned boundary is `p = 1`: `[2, 1]` on the left and `[3]` on the right. `quickSortRange` compares `p - lo = 1` with `hi - p - 1 = 0`, recurses on `[3]` and sets `hi = p = 1`: the second iteration partitions `[2, 1]`, swaps and ends with `[1, 2, 3]`. The `items.len > 1` guard in [`quickSort`](src/efficient_sort.zig#L101) prevents entering with empty or single-element lists, so `high = items.len - 1` is never computed for `len == 0`.

### Merge Sort: ordenar antes de unir / Sort before joining

**ES:** La idea es dividir por mitades hasta listas de uno o cero elementos —ya ordenadas por definición— y **fusionar** dos listas ordenadas en una tercera tomando siempre la cabeza menor. El invariante de `merge` es que, antes de cada paso, `out[0..k)` contiene los `k` elementos menores de los ya consumidos, en orden; de ahí la corrección. Termina porque `k` avanza en cada iteración y los bucles finales vacían el resto. El `<=` de [`src/efficient_sort.zig:117`](src/efficient_sort.zig#L117) hace la fusión **estable**: en un empate gana la cabeza izquierda, que venía antes en la entrada. El coste es `O(n log n)` en todos los casos (siempre hay `log n` niveles y cada nivel fusiona `n` elementos), con `O(n)` de espacio auxiliar. Esta implementación es **top-down** con un buffer de la misma longitud que la lista y devuelve una lista nueva: el llamador decide cuándo liberar el resultado.

**EN:** The idea is to split by halves down to one- or zero-element lists —ordered by definition— and **merge** two sorted lists into a third one by always taking the smaller head. `merge`'s invariant is that, before each step, `out[0..k)` holds the `k` smallest elements consumed so far, in order, which is where correctness comes from. It terminates because `k` advances on every iteration and the trailing loops drain the remainder. The `<=` at [`src/efficient_sort.zig:117`](src/efficient_sort.zig#L117) makes the merge **stable**: on a tie the left head wins, and it came first in the input. Cost is `O(n log n)` in every case (there are always `log n` levels and each level merges `n` elements), with `O(n)` auxiliary space. This implementation is **top-down** with a buffer as long as the list and returns a new list: the caller decides when to free the result.

**Ejemplo razonado / Worked example** — `[4, 1, 3, 2]`:

```text
mid = 2:  [4, 1] -> mid = 1: [4] + [1] -> merge -> [1, 4]
          [3, 2] -> mid = 1: [3] + [2] -> merge -> [2, 3]
merge([1, 4], [2, 3]) -> 1 <= 2 -> 1; 4 <= 2? no -> 2; 4 <= 3? no -> 3; rest -> 4
@memcpy -> [1, 2, 3, 4]
```

La copia de trabajo se obtiene con `allocator.dupe` y el buffer con `allocator.alloc` en [`mergeSort`](src/efficient_sort.zig#L153): ambos se liberan con `defer` al salir, y la lista resultante se construye con `appendSlice` para que su memoria sea independiente de la entrada. Por eso la suite puede comprobar que `output.items.ptr != input.items.ptr` en todos los casos, incluidos vacío y singleton.

The working copy comes from `allocator.dupe` and the buffer from `allocator.alloc` in [`mergeSort`](src/efficient_sort.zig#L153): both are released with `defer` on exit, and the result is built with `appendSlice` so its memory is independent from the input. That is why the suite can check `output.items.ptr != input.items.ptr` in every case, empty and single-element included.

### Heap Sort: conservar solo el orden necesario / Retain only the needed order

**ES:** Un **max-heap** es un árbol binario completo guardado en un slice donde cada padre es `>=` que sus hijos: el máximo está siempre en `items[0]`. Ese es exactamente el orden que el algoritmo necesita, y no el orden total. El heap **plano** evita nodos auxiliares: los hijos de `i` son `2i+1` y `2i+2`, y el padre de `i` es `(i-1)/2`. Los pasos para ordenar son: (1) construir el heap de abajo arriba con `heapBuildRange`, que aplica `siftDownRange` desde `n/2 - 1` hasta `0`: `O(n)`, porque la mayoría de los nodos están cerca de las hojas; (2) repetir `n - 1` veces el intercambio de `items[0]` con el último elemento activo, reducir el prefijo activo y restaurar con `siftDownRange`. El invariante tras cada extracción es triple: el prefijo `[0, active)` es un max-heap, el sufijo `[active, n)` está ordenado, y todo el prefijo es `<=` el sufijo —lo que garantiza que el sufijo recibe el máximo restante. Termina porque `active` baja de uno en uno hasta `1`. El coste es `O(n log n)`: `n` extracciones por `O(log n)` de descenso, con `O(1)` de memoria auxiliar.

**EN:** A **max-heap** is a complete binary tree stored in a slice where every parent is `>=` its children: the maximum is always at `items[0]`. That is exactly the order the algorithm needs, not the total order. The **flat heap** avoids auxiliary nodes: the children of `i` are `2i+1` and `2i+2`, and the parent of `i` is `(i-1)/2`. The sorting steps are: (1) build the heap bottom-up with `heapBuildRange`, which runs `siftDownRange` from `n/2 - 1` down to `0`: `O(n)`, because most nodes sit near the leaves; (2) repeat `n - 1` times: swap `items[0]` with the last active element, shrink the active prefix, and restore it with `siftDownRange`. The invariant after each extraction is threefold: the prefix `[0, active)` is a max-heap, the suffix `[active, n)` is sorted, and the whole prefix is `<=` the suffix —which guarantees the suffix receives the remaining maximum. It terminates because `active` decreases by one until `1`. Cost is `O(n log n)`: `n` extractions times an `O(log n)` descent, with `O(1)` auxiliary memory.

**Ejemplo razonado / Worked example** — `[2, 1, 3]`:

```text
heapBuildRange: i = 1 -> siftDownRange(n = 3, root 1): left 3 >= 3, right out -> [2, 1, 3]
            i = 0 -> siftDownRange(n = 3, root 0): left 1, right 3 -> swap(0, 2) -> [3, 1, 2]
extract 1: swap(0, 2) -> [2, 1, 3]; active = 2; siftDownRange(n = 2, root 0): left 1 < 2 -> stop
extract 2: swap(0, 1) -> [1, 2, 3]; active = 1; stop
```

La guarda `current < half` de [`siftDownRange`](src/efficient_sort.zig#L173) evita leer un hijo izquierdo inexistente: si `current >= n/2`, el nodo no tiene hijos dentro de `n`. Con tamaño **par** el último nodo interno `n/2 - 1` tiene solo hijo izquierdo (`2·(n/2-1)+1 = n-1`), y la comprobación `right < n` cubre el hueco; con tamaño **impar** ese mismo nodo tiene dos hijos y ambas comprobaciones se ejercitan. La suite usa los dos tamaños con los casos de la especificación. `siftDownRange` es también la base de una cola de prioridad, aunque la inserción necesitaría además restaurar el heap hacia arriba.

`siftDownRange`'s `current < half` guard at [`src/efficient_sort.zig:173`](src/efficient_sort.zig#L173) avoids reading a missing left child: if `current >= n/2` the node has no children inside `n`. With an **even** size the last internal node `n/2 - 1` has only a left child (`2·(n/2-1)+1 = n-1`) and the `right < n` check covers the gap; with an **odd** size that same node has two children, so both checks are exercised. The suite uses both parities through the specification's cases. `siftDownRange` is also the basis of a priority queue, although insertion would additionally need upward heap restoration.

### Rojo-negro y LLRB: ordenar enlaces sin formar una cadena / Order links without forming a chain

**ES:** Un árbol binario de búsqueda ordena por comparación, pero sin reglas se degrada a una **cadena** de `n` nodos y sus operaciones pasan de `O(log n)` a `O(n)`. El árbol rojo-negro conserva la búsqueda ordenada y añade reglas de color que garantizan altura `O(log n)`. Esta implementación usa **LLRB 2-3** (Sedgewick): todo enlace rojo se inclina a la izquierda, ningún nodo tiene dos enlaces rojos, y la altura negra es la misma en todos los caminos. `RedBlackNode` es el **nodo propio** de la especificación —`key`, `count`, `color`, `left`, `right`—, sin enlace al padre ni nodos de biblioteca. `count` guarda los duplicados en lugar de rechazarlos o repetir nodos, de modo que la emisión in-order repite cada clave `count` veces y la suma de contadores coincide con el número de inserciones. Los pasos de inserción son: bajar comparando hasta un enlace vacío o un nodo con la misma clave (que incrementa `count`), y al volver reparar en este orden: rotación izquierda si el enlace derecho es rojo y el izquierdo no, rotación derecha si hay dos rojos a la izquierda, y cambio de color si ambos hijos son rojos. `rbInsert` ennegrece la raíz tras cada inserción completa. Termina porque la recursión baja por una rama estrictamente más profunda y las reparaciones no crean ciclos. El coste es `O(log n)` por inserción y `O(n)` por la emisión; el árbol ocupa `O(n)` en el heap y lo libera `rbFree`.

**EN:** A binary search tree orders by comparison, but without rules it degenerates into an `n`-node **chain** and its operations drop from `O(log n)` to `O(n)`. The red-black tree keeps ordered search and adds colour rules that guarantee `O(log n)` height. This implementation uses **LLRB 2-3** (Sedgewick): every red link leans left, no node has two red links, and black height is the same on all paths. `RedBlackNode` is the specification's **own node** —`key`, `count`, `color`, `left`, `right`—, with no parent link and no library nodes. `count` stores duplicates instead of rejecting them or repeating nodes, so in-order emission repeats each key `count` times and the counter sum equals the number of insertions. Insertion steps are: descend by comparison to an empty link or a node with the same key (which increments `count`), then repair on the way up in this order: left rotation when the right link is red and the left is not, right rotation when there are two reds on the left, and colour flip when both children are red. `rbInsert` blackens the root after each completed insertion. It terminates because recursion descends a strictly deeper branch and the repairs create no cycles. Cost is `O(log n)` per insertion and `O(n)` for the emission; the tree occupies `O(n)` heap and `rbFree` releases it.

**Ejemplo razonado / Worked example** — insertar `1, 2, 3` sobre el árbol vacío de [`rbEmpty`](src/efficient_sort.zig#L335):

```text
insert 1: hoja roja 1 -> rbInsert ennegrece -> raíz negra 1
insert 2: 2 > 1 -> hijo derecho rojo, izquierdo nulo -> rotateLeft(1)
          -> raíz 2 (hereda negro), hijo izquierdo 1 rojo
insert 3: 3 > 2 -> hijo derecho rojo, izquierdo rojo -> flipColors(2)
          -> 2 negro, hijos 1 y 3 negros; altura negra 2 en ambos caminos
```

El caso `[1, 2]` de la suite comprueba justo la primera rotación y el `[3, 1, 2]` las rotaciones combinadas; `[3, 2, 1]`, `[1..7]`, su inversa y `[2, 2, 1, 3, 2]` añaden la rotación derecha, la propagación hasta la raíz y los contadores. El recorrido in-order solo demuestra orden: el balance se verifica aparte, nodo a nodo, con los inspectores de solo lectura y los límites de ancestros.

The suite's `[1, 2]` case checks precisely the first rotation and `[3, 1, 2]` the combined rotations; `[3, 2, 1]`, `[1..7]`, its reverse, and `[2, 2, 1, 3, 2]` add the right rotation, root propagation, and the counters. In-order traversal alone proves order only: balance is verified separately, node by node, through the read-only inspectors and ancestor bounds.

### Qué significa «eficiente» aquí / What "efficient" means here

**ES:** Las cuatro operaciones parten de `O(n²)` —comparar todos los pares— y llegan a `O(n log n)` por caminos distintos: quick divide y no necesita memoria extra proporcional; merge y rojo-negro pagan `O(n)` de espacio a cambio de un peor caso acotado y, en el árbol, de inserción ordenada; heap consigue `O(n log n)` con `O(1)` de memoria extra pero no es estable. Ninguna implementación crece a `O(n² log n)` ni reintroduce comparaciones de biblioteca.

**EN:** All four operations start from `O(n²)` —comparing every pair— and reach `O(n log n)` through different paths: quick divides without needing extra proportional memory; merge and red-black pay `O(n)` space in exchange for a bounded worst case and, in the tree, ordered insertion; heap achieves `O(n log n)` with `O(1)` extra memory but is not stable. No implementation grows to `O(n² log n)` or reintroduces library comparisons.

## 🧩 Decisiones de diseño / Design decisions

| Decisión / Decision | Alternativa considerada / Alternative | Razón / Reason |
|---|---|---|
| Partición de **Hoare** con pivote central y recursión sobre el lado menor / **Hoare** partition with middle pivot, recursing on the smaller side | Lomuto con pivote al final; recursión en ambos lados / Lomuto with last pivot; recursing on both sides | Hoare hace menos intercambios con duplicados y el pivote central evita el peor caso en entradas ya ordenadas; recurrir solo el lado menor acota la pila en `O(log n)`. / Hoare performs fewer swaps with duplicates and the middle pivot avoids the worst case on already sorted inputs; recursing only the smaller side keeps the stack within `O(log n)`. |
| Merge **top-down** con buffer único / **Top-down** merge with a single buffer | Merge bottom-up iterativo / Iterative bottom-up merge | Coincide con el pseudocódigo de la especificación y deja el invariante de `merge` en una función pequeña; el buffer se reutiliza por nivel en lugar de asignar en cada fusión. / It matches the specification's pseudocode and keeps `merge`'s invariant in a small function; the buffer is reused per level instead of allocating on each merge. |
| **Heap plano** sobre el slice / **Flat heap** over the slice | Nodos enlazados con hijos explícitos / Linked nodes with explicit children | La especificación lo prefiere: los índices `2i+1` y `2i+2` dan acceso directo sin reservas ni punteros, y el prefijo activo permite separar heap y sufijo ordenado sin copias. / The specification prefers it: indices give direct access without allocations or pointers, and the active prefix separates heap from sorted suffix without copies. |
| **LLRB 2-3** sin enlace al padre / **LLRB 2-3** without parent links | Rojo-negro convencional con padre; Okasaki persistente / Conventional parent-linked red-black; persistent Okasaki | La guía de la familia F4 señala que el LLRB sin ciclos simplifica la propiedad de subárboles; reparar al volver de la recursión no necesita padre y `rbFree` recorre el árbol completo. / The F4 family guide notes that acyclic LLRB simplifies subtree ownership; repairing on the way back needs no parent, and `rbFree` walks the whole tree. |
| `count` dentro del nodo / `count` inside the node | Nodos repetidos por duplicado / Repeated nodes per duplicate | Conserva todas las claves con `O(1)` nodos por valor distinto, y la suma de contadores sirve de invariante comprobable en la suite. / It keeps every key with `O(1)` nodes per distinct value, and the counter sum becomes a checkable invariant in the suite. |
| **Vía B**: superficie pública mínima de paso e inspección / **Path B**: minimal public step and inspection surface | Vía A: la suite accede a funciones privadas / Path A: the suite accesses private functions | Zig no permite importar símbolos privados desde otro archivo del paquete; la especificación autoriza declararlos en el contrato, y con ellos `test/` verifica las invariantes sin booleanos opacos en `src/`. / Zig does not allow importing private symbols from another file of the package; the specification authorises declaring them in the contract, and with them `test/` verifies the invariants without opaque booleans in `src/`. |
| Un archivo de suite con 9 `test` / A single suite file with 9 `test` blocks | Varias suites o un `run_tests` propio / Separate suites or a custom `run_tests` | El paso `test` descubre y ejecuta todos los bloques y propaga el fallo; los casos de ordenamiento comparten tabla y helper, y heap y árbol tienen su propio grupo. / The `test` step discovers and runs every block and propagates failures; the sorting cases share a table and helper, while heap and tree get their own group. |

## 🔀 Adaptaciones idiomáticas / Idiomatic adaptations

| Especificación / Specification | Adaptación / Adaptation | Justificación / Justification |
|---|---|---|
| `src/efficient_sort.ext`, `test/efficient_sort_test.ext` y `test/run_tests.ext` | `src/efficient_sort.zig`, `test/efficient_sort_test.zig`; **sin** `run_tests.zig` | Convención del repositorio Zig: el runner es el paso `test` de `build.zig`, y el `.ext` de la especificación se concreta en `.zig`. / Zig repository convention: the runner is `build.zig`'s `test` step, and the specification's `.ext` becomes `.zig`. |
| `absent` frente a `present([])` | `null` sobre el puntero al `ArrayList` (`?*ArrayList` / `?*const ArrayList`) | Zig distingue la ausencia con un `Optional` nativo y un `ArrayList` vacío es un puntero válido; el contrato devuelve `null` solo cuando la entrada es `null`. / Zig distinguishes absence with a native `Optional`, and an empty `ArrayList` is a valid pointer; the contract returns `null` only for absent input. |
| `quick_sort` / `heap_sort` ordenan en sitio y devuelven la secuencia | Devuelven el **mismo puntero** recibido | El contrato de Zig expresa la identidad del contenedor con el puntero; la suite comprueba `result == input` en todos los casos. / The Zig contract expresses container identity with the pointer; the suite checks `result == input` in every case. |
| `merge_sort` / `red_black_tree_sort` devuelven una secuencia nueva | `?std.ArrayList(i32)` que el **llamador** libera con su `Allocator` | Zig no tiene recolector: sin allocator explícito no hay forma de devolver un contenedor con propiedad clara. / Zig has no garbage collector: without an explicit allocator there is no way to return a container with clear ownership. |
| Heap como árbol binario completo | Heap **plano** sobre `items` con hijos `2i+1` y `2i+2` | La especificación lo pide expresamente para el heap; los índices evitan punteros y reservas por nodo. / The specification explicitly requests it for the heap; indices avoid pointers and per-node allocations. |
| Nodo del árbol con clave, contador, color e hijos | `pub const RedBlackNode` con `key: i32`, `count: usize`, `color`, `left`, `right` | Zig no ofrece un nodo de árbol balanceado reutilizable; el nodo es propio y no supone ninguna biblioteca. / Zig offers no reusable balanced-tree node; the node is own and assumes no library. |
| Ausencia y llamadas inválidas sin códigos numéricos (la especificación prohíbe códigos de éxito) / No numeric success or failure codes | `null` y ausencia de mutación en `siftDown`, `heapBuild`, `rbInsert`, `rbEmpty`, `rbToSequence` | La especificación prohíbe códigos numéricos de éxito o fallo; `siftDown` inválido devuelve `null` y no toca la lista. / The specification forbids numeric success or failure codes; an invalid `siftDown` returns `null` and leaves the list untouched. |
| Dominio de enteros sin acotar | `i32` con negativos vía `<`, `>` y `==` | El contrato incluye el caso de negativos; no se restan claves, así que no hay desbordamiento en las comparaciones. / The contract includes the negatives case; keys are never subtracted, so comparisons cannot overflow. |
| Recursión con posible cadena de `n` nodos | Sin TCO garantizado; se documenta la cota real de pila | Zig no garantiza *tail call optimization*; quick acota su pila por construcción, merge usa `log n` niveles y el árbol desciende por una rama. / Zig does not guarantee tail call optimisation; quick bounds its stack by construction, merge uses `log n` levels, and the tree descends a single branch. |

## 🚨 Indicadores de fallo / Failure indicators

| Operación / Operation | Situación de fallo / Failure situation | Indicador / Indicator | Ejemplo / Example |
|---|---|---|---|
| `quickSort` | Entrada ausente / Absent input | `null` | `quickSort(null) == null` |
| `mergeSort` | Entrada ausente; fallo de `dupe`, `alloc` o `appendSlice` / Absent input; allocation failure | `null` | `mergeSort(allocator, null) == null` |
| `heapSort` | Entrada ausente / Absent input | `null` | `heapSort(null) == null` |
| `redBlackTreeSort` | Entrada ausente; fallo de reserva del árbol, de un nodo o de la salida / Absent input; tree, node, or output allocation failure | `null` | `redBlackTreeSort(allocator, null) == null` |
| `heapBuild` | Entrada ausente / Absent input | `null` | `heapBuild(null) == null` |
| `siftDown` | Entrada ausente; `root >= active`; `active > items.len` (sin mutar) / Absent input; invalid range (no mutation) | `null` | `siftDown(&list, 2, 2) == null` |
| `rbEmpty` | Fallo de reserva de la cabecera del árbol / Tree header allocation failure | `null` | — |
| `rbInsert` | Fallo de reserva del nodo hoja / Leaf node allocation failure | `null` | — |
| `rbToSequence` | Fallo de reserva de la salida / Output allocation failure | `null` | — |
| `rbRoot`, `rbLeft`, `rbRight` | Enlace inexistente (árbol vacío, hoja) / Missing link (empty tree, leaf) | `null` | `rbRoot(&empty_tree) == null` |
| **Entrada ausente / Absent input** | `null`, distinto de `[]`, `[0]` y `[-1]` presentes / `null`, distinct from present `[]`, `[0]`, `[-1]` | `null` en las cuatro operaciones / `null` in all four operations | `[144](test/efficient_sort_test.zig#L144)` lo verifica en los tres valores / checks all three values |

**ES:** El indicador nunca colisiona con una salida válida: `null` es un puntero ausente, no una lista vacía ni un centinela numérico. Un `ArrayList` presente y vacío se devuelve como valor válido, y la suite lo comprueba en el caso de vacío y singleton.

**EN:** The indicator never collides with a valid output: `null` is a missing pointer, not an empty list or a numeric sentinel. A present, empty `ArrayList` is returned as a valid value, and the suite checks it in the empty and single-element case.

## ✅ Cobertura de pruebas / Test coverage

| Caso de la especificación / Specification case | Cubierto / Covered | Prueba / Test | Notas / Notes |
|---|---|:--:|---|
| Secuencia desordenada / Unordered sequence `[12, 11, 13, 5, 6, 7]` | Sí / Yes | [`test/efficient_sort_test.zig:23`](test/efficient_sort_test.zig#L23) → tests en `:109`, `:113`, `:117`, `:121` | Los cuatro algoritmos, cada uno con su lista aislada. / All four algorithms, each with its own isolated list. |
| Secuencia con duplicados / Duplicates `[4, 10, 3, 5, 1, 4]` | Sí / Yes | [`test/efficient_sort_test.zig:24`](test/efficient_sort_test.zig#L24) → tests en `:109`, `:113`, `:117`, `:121` | `expectEqualSlices` conserva longitudes y frecuencias. / Slices comparison preserves lengths and frequencies. |
| Todos iguales / All equal `[5, 5, 5]` | Sí / Yes | [`test/efficient_sort_test.zig:25`](test/efficient_sort_test.zig#L25) | Cubre la partición de Hoare con claves iguales al pivote. / Exercises Hoare partition with keys equal to the pivot. |
| Ascendente / Ascending `[1, 2, 3, 4, 5]` | Sí / Yes | [`test/efficient_sort_test.zig:26`](test/efficient_sort_test.zig#L26) | Entrada ya ordenada; comprueba que el pivote central no degrada. / Already sorted input; checks the middle pivot does not degrade. |
| Secuencia ordenada inversamente / Reverse-ordered `[9, 8, 7, 6, 5, 4]` | Sí / Yes | [`test/efficient_sort_test.zig:27`](test/efficient_sort_test.zig#L27) | Peor caso de inserción del árbol y de la partición. / Worst case for tree insertion and partitioning. |
| Secuencia de tamaño impar y par / Odd and even sizes `[3, 1, 2]`, `[4, 2, 1, 3]` | Sí / Yes | [`test/efficient_sort_test.zig:28`](test/efficient_sort_test.zig#L28) | Dos pares en un mismo caso; el par (`n = 4`) da un nodo con solo hijo izquierdo en el heap. / Two pairs in one case; the even size (`n = 4`) yields a heap node with only a left child. |
| Secuencia con negativos / Negatives `[0, -5, 7, -2, 3]` | Sí / Yes | [`test/efficient_sort_test.zig:32`](test/efficient_sort_test.zig#L32) | Verifica el dominio `i32` con signo. / Checks the signed `i32` domain. |
| Dos elementos / Two elements `[2, 1]`, `[1, 2]`, `[1, 1]` | Sí / Yes | [`test/efficient_sort_test.zig:33`](test/efficient_sort_test.zig#L33) | Tres pares en un caso: desordenado, ordenado y duplicado. / Three pairs in one case: unordered, ordered, duplicated. |
| Negativos repetidos / Repeated negatives `[-1, 0, -1]` | Sí / Yes | [`test/efficient_sort_test.zig:38`](test/efficient_sort_test.zig#L38) | Descarta el centinela `-1` como indicador de fallo. / Rules out `-1` as a failure sentinel. |
| Un solo elemento y vacía / Single element and empty `[1]`, `[]` | Sí / Yes | [`test/efficient_sort_test.zig:39`](test/efficient_sort_test.zig#L39) y `:125` | Incluye identidad y ausencia de almacenamiento compartido en vacío y singleton. / Includes identity and absence of shared storage for empty and singleton. |
| Entrada ausente, si es representable / Absent input, if representable | Sí / Yes | [`test/efficient_sort_test.zig:144`](test/efficient_sort_test.zig#L144) | `null` en las cuatro operaciones, comparado con `[]`, `[0]` y `[-1]` presentes. / `null` in all four operations, compared against present `[]`, `[0]`, `[-1]`. |

**ES:** Agrupamiento aplicado: `unidad/variante → casos aplicables → grupo lógico → archivo/suite → runner`. Los diez casos de ordenamiento forman una tabla (`sort_cases`, [`test/efficient_sort_test.zig:22`](test/efficient_sort_test.zig#L22)) que dos helpers recorren —`run_in_place` en `:76` para quick/heap y `run_copy` en `:91` para merge/rojo-negro—, de modo que cada uno de los cuatro tests `:109`–`:121` cubre las diez filas sin duplicar constantes; las filas con varios pares (impar/par, dos elementos, uno y vacía) son un caso con varios pares, no casos distintos. La ausencia va en un grupo propio (`:144`) porque su contrato es distinto, y la independencia de contenedores de merge y rojo-negro en `[]` y `[1]` se comprueba aparte en `:125`. El heap tiene dos grupos: invariantes tras construir y tras cada extracción (`:189`, con `check_heap_state` en `:173`) y llamadas inválidas sin mutación (`:213`). El árbol tiene un grupo de invariantes tras **cada** inserción (`:258`, con `check_node` en `:227` y `check_tree` en `:251`). Todo se ejecuta en la suite única `test/efficient_sort_test.zig` mediante el paso `test` de `build.zig` (`zig build test --summary all`), que agregó 9 tests y propagó su resultado al proceso.

**EN:** Grouping applied: `unit/variant → applicable cases → logical group → file/suite → runner`. The ten sorting cases form a table (`sort_cases`, [`test/efficient_sort_test.zig:22`](test/efficient_sort_test.zig#L22)) walked by two helpers —`run_in_place` at `:76` for quick/heap and `run_copy` at `:91` for merge/red-black—, so each of the four tests `:109`–`:121` covers the ten rows without duplicating constants; rows with several pairs (odd/even, two elements, single and empty) are one case with several pairs, not separate cases. Absence gets its own group (`:144`) because its contract differs, and merge/red-black container independence for `[]` and `[1]` is checked separately at `:125`. The heap has two groups: invariants after building and after each extraction (`:189`, with `check_heap_state` at `:173`) and invalid calls without mutation (`:213`). The tree has one invariants group after **each** insertion (`:258`, with `check_node` at `:227` and `check_tree` at `:251`). Everything runs in the single suite `test/efficient_sort_test.zig` through `build.zig`'s `test` step (`zig build test --summary all`), which aggregated 9 tests and propagated the result to the process.

## ⚠️ Limitaciones conocidas / Known limitations

| Limitación / Limitation | Impacto / Impact | Alternativa o plan / Workaround or plan |
|---|---|---|
| El dominio es `i32`; no hay versión genérica sobre un tipo comparable / The domain is `i32`; there is no generic version over a comparable type | Quien necesite otro tipo de clave debe adaptar las firmas / Anyone needing another key type must adapt the signatures | La especificación fija enteros con negativos; Zig resolvería la generalización con un parámetro `comptime` sobre el tipo de elemento. / The specification fixes signed integers; Zig would handle generalisation with a `comptime` element-type parameter. |
| Sin borrado balanceado ni cola de prioridad completa / No balanced deletion or full priority queue | Solo se cubre lo que pide la especificación; `siftDownRange` es base, no API de cola / Only what the specification requires is covered; `siftDownRange` is a basis, not a queue API | La especificación los declara ejercicios futuros; la inserción requeriría restaurar el heap hacia arriba. / The specification declares them future exercises; insertion would need upward heap restoration. |
| El acta de evidencia declara `verdict=red` con `test_exit=1` / The evidence record declares `verdict=red` with `test_exit=1` | Lectores que comparen README y acta ven veredictos distintos / Readers comparing README and record see different verdicts | Causa medida: `scripts/data/zig_test.sh` reutilizó la caché, la salida decía `run test cached` y el script no encontró el resumen `; N/N tests passed`. Con caché vacía la misma suite da `9/9 tests passed`, y `naive_sort` falla igual: es un artefacto del script, no del módulo. / Measured cause: the script reused the cache, the output said `run test cached`, and it found no `; N/N tests passed` summary. On an empty cache the same suite reports `9/9 tests passed`, and `naive_sort` fails identically: a script artifact, not a module defect. |
| Sin ejecución concurrente / No concurrent execution | El módulo es de un solo hilo / The module is single-threaded | La especificación no pide paralelismo; añadirlo cambiaría las firmas y la propiedad de los buffers. / The specification does not require parallelism; adding it would change the signatures and buffer ownership. |

## 📝 Notas de implementación / Implementation Notes

**ES:** Recursión e iteración: `quickSortRange` recurre solo sobre la partición menor e itera la mayor, así que la pila queda en `O(log n)`; `mergeSortRange` baja `log n` niveles; `siftDownRange` es iterativo y `heapBuildRange` recorre índices hacia atrás; `insertNode` y `appendInOrder` recorren una rama del árbol. Zig no garantiza *tail call optimization*, y aquí no se depende de ella: ninguna recursión es de cola ilimitada por diseño. Los helpers internos (`partition`, `merge`, `siftDownRange`, `heapBuildRange`, `rotateLeft`, `rotateRight`, `flipColors`, `insertNode`, `appendInOrder`, `freeNodes`) son privados y no forman API.

**EN:** Recursion and iteration: `quickSortRange` recurses only on the smaller partition and iterates the larger one, so the stack stays at `O(log n)`; `mergeSortRange` goes `log n` levels deep; `siftDownRange` is iterative and `heapBuildRange` walks indices backwards; `insertNode` and `appendInOrder` follow a single tree branch. Zig does not guarantee tail call optimisation, and nothing here relies on it: no recursion is unbounded-tail by design. The internal helpers (`partition`, `merge`, `siftDownRange`, `heapBuildRange`, `rotateLeft`, `rotateRight`, `flipColors`, `insertNode`, `appendInOrder`, `freeNodes`) are private and are not an API.

**ES:** Memoria y propiedad: Zig no tiene recolector. `mergeSort` hace `dupe` de la entrada, reserva un buffer de `n`, ordena sobre la copia y construye la salida con `appendSlice`; copia y buffer se liberan con `defer`, y la salida queda en propiedad del llamador, que la libera con `deinit`. `redBlackTreeSort` crea el árbol con `rbEmpty`, lo libera con `defer rbFree` y devuelve la secuencia in-order también al llamador. `RedBlackTree` guarda su `Allocator` para que `rbFree` y `rbToSequence` usen el mismo que reservó; `freeNodes` recorre en post-orden y destruye cada nodo. Los errores de reserva no dejan memoria a medias: `insertNode` devuelve `null` antes de reservar cuando la reserva falla, y `mergeSort` libera lo ya reservado antes de devolver `null`. `std.testing.allocator` detecta cualquier fuga en la suite, que libera cada lista y cada árbol que crea.

**EN:** Memory and ownership: Zig has no garbage collector. `mergeSort` `dupe`s the input, allocates an `n`-long buffer, sorts the copy, and builds the output with `appendSlice`; copy and buffer are released with `defer`, and the output belongs to the caller, who releases it with `deinit`. `redBlackTreeSort` creates the tree with `rbEmpty`, releases it with `defer rbFree`, and returns the in-order sequence to the caller too. `RedBlackTree` stores its `Allocator` so `rbFree` and `rbToSequence` use the one that allocated; `freeNodes` walks post-order and destroys each node. Allocation failures leave no half-built memory: `insertNode` returns `null` before allocating when the allocation fails, and `mergeSort` frees what it already took before returning `null`. `std.testing.allocator` detects any leak in the suite, which releases every list and every tree it creates.

**ES:** Ausencia y contenedores: la ausencia es `null` sobre `?*ArrayList` o `?*const ArrayList`, la forma nativa de Zig; un `ArrayList` vacío es un valor presente y válido, y la suite lo distingue explícitamente con `[]`, `[0]` y `[-1]`. `std.ArrayList(i32)` se inicializa con `.empty` y todas sus operaciones reciben el allocator, que en la suite es `std.testing.allocator`. No hay `Option`/`Result` de estilo: solo el `?` nativo del lenguaje, justificado por la restricción de distinguir ausencia de vacío.

**EN:** Absence and containers: absence is `null` over `?*ArrayList` or `?*const ArrayList`, Zig's native form; an empty `ArrayList` is a present, valid value, and the suite tells them apart explicitly with `[]`, `[0]`, and `[-1]`. `std.ArrayList(i32)` is initialised with `.empty` and every operation receives the allocator, which in the suite is `std.testing.allocator`. There is no stylistic `Option`/`Result`: only the language's native `?`, justified by the restriction of distinguishing absence from emptiness.

**ES:** Superficie de prueba (Vía B): como `test/` no puede importar privados de `src/`, el contrato declara `heapBuild`, `siftDown`, `rbEmpty`, `rbInsert`, `rbToSequence`, `rbFree` y los inspectores `rbRoot`, `rbKey`, `rbCount`, `rbIsRed`, `rbLeft`, `rbRight`. `siftDown` declara su precondición `0 <= root < active <= items.len` y devuelve `null` sin mutar cuando no se cumple; `rbToSequence` y `rbFree` documentan que usan el allocator del árbol. No hay rotaciones públicas, ni booleanos opacos: los tests reconstruyen el balance ellos mismos con colores, contadores, límites de ancestros y altura negra. Organización de la suite: un archivo, 9 `test` y helpers compartidos (`make_list`, `check_slices`, `check_flag`, `check_count`), con mensajes que imprimen el valor esperado y el hallado antes de devolver el error, porque `std.testing.expectEqual` no acepta mensaje.

**EN:** Test surface (Path B): since `test/` cannot import private symbols from `src/`, the contract declares `heapBuild`, `siftDown`, `rbEmpty`, `rbInsert`, `rbToSequence`, `rbFree`, and the inspectors `rbRoot`, `rbKey`, `rbCount`, `rbIsRed`, `rbLeft`, `rbRight`. `siftDown` states its precondition `0 <= root < active <= items.len` and returns `null` without mutating when it is not met; `rbToSequence` and `rbFree` document that they use the tree's allocator. There are no public rotations and no opaque booleans: the tests rebuild balance themselves from colours, counters, ancestor bounds, and black height. Suite organisation: one file, 9 `test` blocks, and shared helpers (`make_list`, `check_slices`, `check_flag`, `check_count`) whose messages print expected and found values before returning the error, because `std.testing.expectEqual` accepts no message.

### 🌐 Otras implementaciones / Other implementations

Este proyecto también está implementado en otros lenguajes. Explora el repositorio principal para consultar las demás versiones.

This project is also implemented in other languages. Explore the main repository to see the other versions.

---

## 🔍 Checklist de validación / Validation checklist

- [x] **ES:** La suite nativa se ejecutó y su salida real está copiada en este README. / **EN:** The native suite ran and its real output is copied in this README.
- [x] **ES:** _Algoritmos y operaciones_ incluye explicación teórica (idea, invariantes, terminación, coste) y ejemplo razonado. / **EN:** _Algorithms & Operations_ includes theoretical explanation (idea, invariants, termination, cost) and a worked example.
- [x] **ES:** Cada caso de la especificación tiene su fila en _Cobertura de pruebas_. / **EN:** Every specification case has its row in _Test coverage_.
- [x] **ES:** Cada desviación del pseudocódigo, de representación (incluido `null` para `absent`) o de ubicación esperada está en _Adaptaciones idiomáticas_. / **EN:** Every deviation from pseudocode, representation (including `null` for `absent`), or expected location is in _Idiomatic adaptations_.
- [x] **ES:** Cada operación con fallo posible y su coste real/mutabilidad está en _Indicadores de fallo_ y _Algoritmos y operaciones_. / **EN:** Every fallible operation and its actual cost/mutability is in _Failure indicators_ and _Algorithms & Operations_.
- [x] **ES:** No hay rutas absolutas del autor, credenciales ni salidas inventadas. / **EN:** No author absolute paths, credentials, or invented outputs.
- [x] **ES:** Los enlaces relativos resuelven dentro del repositorio y el documento es bilingüe. / **EN:** Relative links resolve inside the repository and the document is bilingual.
- [x] **ES:** Ninguna sección copia en bloque lo que ya dice la especificación. / **EN:** No section copies the specification verbatim.

---

## 📚 Referencias / References

| Tipo / Kind | Referencia / Reference |
|---|---|
| Especificación / Specification | [`08_Efficient_Sort.md`](../../../../docs/core/algorithms/08_Efficient_Sort.md) |
| Guía por familias / Family guide | [`08_Efficient_Sort.md`](../../../../docs/implementations/08_Efficient_Sort.md) |
| Primera base del lenguaje / First language reference | `data_structures_basics` — [`zig/core/algorithms/data_structures_basics/`](../data_structures_basics/README.md) |
| Segunda base del lenguaje / Second language reference | `numbers` — [`zig/core/foundations/numbers/`](../../foundations/numbers/README.md) |
| Guía de inicialización / Initialisation guide | [`core/00_Project_Initialization_Guide.md`](../../../../docs/core/00_Project_Initialization_Guide.md) |
| Adaptaciones idiomáticas / Idiomatic adaptations | [`AGENT_Template.md`](../../../../docs/AGENT_Template.md) |
| Validación de la documentación / Documentation validation | [`WORKFLOW.md`](../../../../docs/WORKFLOW.md) |
| Acta de evidencia / Evidence record | [`docs/evidence/algorithms/efficient_sort/zig.md`](https://github.com/yorche3/programming_languages/blob/main/docs/evidence/algorithms/efficient_sort/zig.md) |
| Documentación oficial del lenguaje / Language official docs | [Zig Language Reference 0.17.1](https://ziglang.org/documentation/0.17.1/) |

---

*[← Volver a Algoritmos Puros](../README.md)*

*🌐 [github.com/yorche3/programming_languages](https://github.com/yorche3/programming_languages) · [GitHub Pages](https://yorche3.github.io/programming_languages/)*
