// Casos de prueba de la especificación 08_Efficient_Sort.md (11 filas).
//
// Adaptación de Zig: la entrada ausente es `null` (`?*ArrayList` / `?*const
// ArrayList`), distinta de una lista presente y vacía. Las filas con varias
// entradas (impar/par, dos elementos, un elemento y vacía) son un solo caso con
// varios pares. quick/heap ordenan en sitio y devuelven el mismo puntero;
// merge/rojo-negro devuelven otra lista del llamador y no tocan la entrada.
// Cada caso construye sus propias listas con el allocator de `std.testing`,
// que avisa de fugas. Las invariantes de heap y árbol se verifican aquí con
// la superficie de inspección que declara el contrato (Vía B).

const std = @import("std");
const efficient_sort = @import("efficient_sort");

const List = std.ArrayList(i32);
const allocator = std.testing.allocator;

const Pair = struct { standard_input: []const i32, standard_output: []const i32 };

const SortCase = struct { name: []const u8, pairs: []const Pair };

const sort_cases = [_]SortCase{
    .{ .name = "unordered sequence", .pairs = &.{.{ .standard_input = &.{ 12, 11, 13, 5, 6, 7 }, .standard_output = &.{ 5, 6, 7, 11, 12, 13 } }} },
    .{ .name = "sequence with duplicates", .pairs = &.{.{ .standard_input = &.{ 4, 10, 3, 5, 1, 4 }, .standard_output = &.{ 1, 3, 4, 4, 5, 10 } }} },
    .{ .name = "all equal", .pairs = &.{.{ .standard_input = &.{ 5, 5, 5 }, .standard_output = &.{ 5, 5, 5 } }} },
    .{ .name = "ascending", .pairs = &.{.{ .standard_input = &.{ 1, 2, 3, 4, 5 }, .standard_output = &.{ 1, 2, 3, 4, 5 } }} },
    .{ .name = "reverse-ordered sequence", .pairs = &.{.{ .standard_input = &.{ 9, 8, 7, 6, 5, 4 }, .standard_output = &.{ 4, 5, 6, 7, 8, 9 } }} },
    .{ .name = "odd and even sized sequences", .pairs = &.{
        .{ .standard_input = &.{ 3, 1, 2 }, .standard_output = &.{ 1, 2, 3 } },
        .{ .standard_input = &.{ 4, 2, 1, 3 }, .standard_output = &.{ 1, 2, 3, 4 } },
    } },
    .{ .name = "sequence with negatives", .pairs = &.{.{ .standard_input = &.{ 0, -5, 7, -2, 3 }, .standard_output = &.{ -5, -2, 0, 3, 7 } }} },
    .{ .name = "two elements", .pairs = &.{
        .{ .standard_input = &.{ 2, 1 }, .standard_output = &.{ 1, 2 } },
        .{ .standard_input = &.{ 1, 2 }, .standard_output = &.{ 1, 2 } },
        .{ .standard_input = &.{ 1, 1 }, .standard_output = &.{ 1, 1 } },
    } },
    .{ .name = "repeated negatives", .pairs = &.{.{ .standard_input = &.{ -1, 0, -1 }, .standard_output = &.{ -1, -1, 0 } }} },
    .{ .name = "single element and empty", .pairs = &.{
        .{ .standard_input = &.{1}, .standard_output = &.{1} },
        .{ .standard_input = &.{}, .standard_output = &.{} },
    } },
};

fn make_list(values: []const i32) !List {
    var list: List = .empty;
    errdefer list.deinit(allocator);
    try list.appendSlice(allocator, values);
    return list;
}

fn check_slices(subject: []const u8, expected: []const i32, actual: []const i32) !void {
    std.testing.expectEqualSlices(i32, expected, actual) catch |err| {
        std.debug.print("{s} should be {any}, found {any}\n", .{ subject, expected, actual });
        return err;
    };
}

fn check_flag(subject: []const u8, expected: bool, actual: bool) !void {
    std.testing.expectEqual(expected, actual) catch |err| {
        std.debug.print("{s} should be {}, found {}\n", .{ subject, expected, actual });
        return err;
    };
}

fn check_count(subject: []const u8, expected: usize, actual: usize) !void {
    std.testing.expectEqual(expected, actual) catch |err| {
        std.debug.print("{s} should be {d}, found {d}\n", .{ subject, expected, actual });
        return err;
    };
}

const InPlaceFn = *const fn (?*List) ?*List;
const CopyFn = *const fn (std.mem.Allocator, ?*const List) ?List;

fn run_in_place(label: []const u8, sort: InPlaceFn) !void {
    for (sort_cases) |case| {
        for (case.pairs, 0..) |pair, index| {
            var list = try make_list(pair.standard_input);
            defer list.deinit(allocator);
            var subject_buf: [128]u8 = undefined;
            const subject = try std.fmt.bufPrint(&subject_buf, "{s} on {s} #{d}", .{ label, case.name, index });
            const result = sort(&list);
            try check_flag(subject, true, result != null);
            try check_flag(subject, true, result.? == &list);
            try check_slices(subject, pair.standard_output, list.items);
        }
    }
}

fn run_copy(label: []const u8, sort: CopyFn) !void {
    for (sort_cases) |case| {
        for (case.pairs, 0..) |pair, index| {
            var input = try make_list(pair.standard_input);
            defer input.deinit(allocator);
            var subject_buf: [128]u8 = undefined;
            const subject = try std.fmt.bufPrint(&subject_buf, "{s} on {s} #{d}", .{ label, case.name, index });
            const result = sort(allocator, &input);
            try check_flag(subject, true, result != null);
            var output = result.?;
            defer output.deinit(allocator);
            try check_slices(subject, pair.standard_output, output.items);
            try check_slices(subject, pair.standard_input, input.items);
            try check_flag(subject, true, output.items.ptr != input.items.ptr or input.items.len == 0);
        }
    }
}

test "quickSort sorts every case in place" {
    try run_in_place("quickSort", efficient_sort.quickSort);
}

test "heapSort sorts every case in place" {
    try run_in_place("heapSort", efficient_sort.heapSort);
}

test "mergeSort sorts every case into a new list" {
    try run_copy("mergeSort", efficient_sort.mergeSort);
}

test "redBlackTreeSort sorts every case into a new list" {
    try run_copy("redBlackTreeSort", efficient_sort.redBlackTreeSort);
}

test "merge and red-black outputs of empty and single inputs are distinct containers" {
    const sorts = [_]CopyFn{ efficient_sort.mergeSort, efficient_sort.redBlackTreeSort };
    for (sorts) |sort| {
        var empty: List = .empty;
        var single = try make_list(&.{1});
        defer single.deinit(allocator);
        var maybe_empty = sort(allocator, &empty);
        defer if (maybe_empty) |*out| out.deinit(allocator);
        var maybe_single = sort(allocator, &single);
        defer if (maybe_single) |*out| out.deinit(allocator);
        try check_flag("sort of empty and single should be present", true, maybe_empty != null and maybe_single != null);
        const out_empty = maybe_empty.?;
        const out_single = maybe_single.?;
        try check_flag("sort of single should not share storage with input", true, out_single.items.ptr != single.items.ptr);
        try check_slices("sort of single should keep input", &.{1}, single.items);
        try check_count("sort of empty should return an empty list", 0, out_empty.items.len);
    }
}

test "absent input stays absent and differs from present lists" {
    try check_flag("quickSort of absent should be absent", true, efficient_sort.quickSort(null) == null);
    try check_flag("heapSort of absent should be absent", true, efficient_sort.heapSort(null) == null);
    try check_flag("mergeSort of absent should be absent", true, efficient_sort.mergeSort(allocator, null) == null);
    try check_flag("redBlackTreeSort of absent should be absent", true, efficient_sort.redBlackTreeSort(allocator, null) == null);

    const distinct = [_][]const i32{ &.{}, &.{0}, &.{-1} };
    for (distinct) |values| {
        var a = try make_list(values);
        defer a.deinit(allocator);
        try check_flag("quickSort of present list should not be absent", true, efficient_sort.quickSort(&a) != null);
        try check_slices("quickSort should keep the present list", values, a.items);
        var b = try make_list(values);
        defer b.deinit(allocator);
        try check_flag("heapSort of present list should not be absent", true, efficient_sort.heapSort(&b) != null);
        try check_slices("heapSort should keep the present list", values, b.items);
        var c = try make_list(values);
        defer c.deinit(allocator);
        var m = efficient_sort.mergeSort(allocator, &c);
        try check_flag("mergeSort of present list should not be absent", true, m != null);
        if (m) |*out| out.deinit(allocator);
        var r = efficient_sort.redBlackTreeSort(allocator, &c);
        try check_flag("redBlackTreeSort of present list should not be absent", true, r != null);
        if (r) |*out| out.deinit(allocator);
    }
}

// Heap: propiedad padre >= hijos en el prefijo activo, sufijo ordenado y
// prefijo <= sufijo.
fn check_heap_state(subject: []const u8, items: []const i32, active: usize) !void {
    var i: usize = 0;
    while (i < active) : (i += 1) {
        const left = 2 * i + 1;
        const right = left + 1;
        if (left < active) try check_flag(subject, true, items[i] >= items[left]);
        if (right < active) try check_flag(subject, true, items[i] >= items[right]);
    }
    if (active < items.len) {
        try check_flag(subject, true, std.sort.isSorted(i32, items[active..], {}, std.sort.asc(i32)));
        var max_prefix: i32 = std.math.minInt(i32);
        for (items[0..active]) |value| max_prefix = @max(max_prefix, value);
        try check_flag(subject, true, max_prefix <= items[active]);
    }
}

test "heap invariants hold after build and after each extraction" {
    for (sort_cases) |case| {
        for (case.pairs, 0..) |pair, index| {
            var list = try make_list(pair.standard_input);
            defer list.deinit(allocator);
            var subject_buf: [128]u8 = undefined;
            const subject = try std.fmt.bufPrint(&subject_buf, "heap on {s} #{d}", .{ case.name, index });
            const built = efficient_sort.heapBuild(&list);
            try check_flag(subject, true, built != null and built.? == &list);
            try check_heap_state(subject, list.items, list.items.len);

            var active = list.items.len;
            while (active > 1) {
                std.mem.swap(i32, &list.items[0], &list.items[active - 1]);
                active -= 1;
                const stepped = efficient_sort.siftDown(&list, active, 0);
                try check_flag(subject, true, stepped != null and stepped.? == &list);
                try check_heap_state(subject, list.items, active);
            }
            try check_slices(subject, pair.standard_output, list.items);
        }
    }
}

test "heap helpers reject absent and invalid calls without mutation" {
    try check_flag("heapBuild of absent should be absent", true, efficient_sort.heapBuild(null) == null);
    try check_flag("siftDown of absent should be absent", true, efficient_sort.siftDown(null, 1, 0) == null);

    var list = try make_list(&.{ 1, 2, 3 });
    defer list.deinit(allocator);
    try check_flag("siftDown with root equal to active should be absent", true, efficient_sort.siftDown(&list, 2, 2) == null);
    try check_flag("siftDown with root beyond active should be absent", true, efficient_sort.siftDown(&list, 2, 3) == null);
    try check_flag("siftDown with active beyond length should be absent", true, efficient_sort.siftDown(&list, 4, 0) == null);
    try check_slices("invalid siftDown should not mutate the list", &.{ 1, 2, 3 }, list.items);
}

const Summary = struct { black_height: usize, count_sum: usize };

fn check_node(
    subject: []const u8,
    node: ?*const efficient_sort.RedBlackNode,
    lower: ?i32,
    upper: ?i32,
    parent_red: bool,
) !Summary {
    const current = node orelse return .{ .black_height = 1, .count_sum = 0 };
    const key = efficient_sort.rbKey(current);
    if (lower) |bound| try check_flag(subject, true, key > bound);
    if (upper) |bound| try check_flag(subject, true, key < bound);
    const red = efficient_sort.rbIsRed(current);
    try check_flag(subject, false, parent_red and red);
    try check_flag(subject, true, efficient_sort.rbCount(current) > 0);
    if (efficient_sort.rbRight(current)) |right| try check_flag(subject, false, efficient_sort.rbIsRed(right));
    const left = try check_node(subject, efficient_sort.rbLeft(current), lower, key, red);
    const right = try check_node(subject, efficient_sort.rbRight(current), key, upper, red);
    try check_count(subject, left.black_height, right.black_height);
    return .{
        .black_height = left.black_height + @intFromBool(!red),
        .count_sum = left.count_sum + right.count_sum + efficient_sort.rbCount(current),
    };
}

fn check_tree(subject: []const u8, tree: *const efficient_sort.RedBlackTree, inserted: usize) !void {
    const root = efficient_sort.rbRoot(tree);
    if (root) |r| try check_flag(subject, false, efficient_sort.rbIsRed(r));
    const summary = try check_node(subject, root, null, null, false);
    try check_count(subject, inserted, summary.count_sum);
}

test "red-black tree keeps its invariants after every insertion" {
    const scenarios = [_][]const i32{
        &.{ 1, 2 },
        &.{ 3, 2, 1 },
        &.{ 3, 1, 2 },
        &.{ 1, 2, 3, 4, 5, 6, 7 },
        &.{ 7, 6, 5, 4, 3, 2, 1 },
        &.{ 2, 2, 1, 3, 2 },
    };
    for (scenarios, 0..) |values, index| {
        var subject_buf: [64]u8 = undefined;
        const subject = try std.fmt.bufPrint(&subject_buf, "red-black scenario #{d}", .{index});
        const maybe_tree = efficient_sort.rbEmpty(allocator);
        try check_flag(subject, true, maybe_tree != null);
        const tree = maybe_tree.?;
        defer efficient_sort.rbFree(tree);
        try check_tree(subject, tree, 0);
        for (values, 1..) |value, inserted| {
            const result = efficient_sort.rbInsert(tree, value);
            try check_flag(subject, true, result != null);
            try check_tree(subject, tree, inserted);
        }
        const maybe_sequence = efficient_sort.rbToSequence(tree);
        try check_flag(subject, true, maybe_sequence != null);
        var sequence = maybe_sequence.?;
        defer sequence.deinit(allocator);
        const expected = try allocator.dupe(i32, values);
        defer allocator.free(expected);
        std.mem.sort(i32, expected, {}, std.sort.asc(i32));
        try check_slices(subject, expected, sequence.items);
    }
}
