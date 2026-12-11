const std = @import("std");

/// Tracks tab recency by stable tab IDs. The newest tab is at the end.
pub const TabMru = struct {
    ids: std.ArrayList(u64) = .empty,

    pub fn deinit(self: *TabMru, alloc: std.mem.Allocator) void {
        self.ids.deinit(alloc);
    }

    pub fn activate(self: *TabMru, alloc: std.mem.Allocator, id: u64) !void {
        if (std.mem.indexOfScalar(u64, self.ids.items, id)) |index| {
            _ = self.ids.orderedRemove(index);
        }
        try self.ids.append(alloc, id);
    }

    pub fn remove(self: *TabMru, id: u64) void {
        if (std.mem.indexOfScalar(u64, self.ids.items, id)) |index| {
            _ = self.ids.orderedRemove(index);
        }
    }

    pub fn previous(self: *const TabMru, current: u64) ?u64 {
        var index = self.ids.items.len;
        while (index > 0) {
            index -= 1;
            const id = self.ids.items[index];
            if (id != current) return id;
        }
        return null;
    }
};

test "TabMru toggles between two tabs" {
    var mru: TabMru = .{};
    defer mru.deinit(std.testing.allocator);

    try mru.activate(std.testing.allocator, 1);
    try mru.activate(std.testing.allocator, 2);
    try std.testing.expectEqual(@as(?u64, 1), mru.previous(2));

    try mru.activate(std.testing.allocator, 1);
    try std.testing.expectEqual(@as(?u64, 2), mru.previous(1));
}

test "TabMru falls back after a tab closes" {
    var mru: TabMru = .{};
    defer mru.deinit(std.testing.allocator);

    try mru.activate(std.testing.allocator, 1);
    try mru.activate(std.testing.allocator, 3);
    try mru.activate(std.testing.allocator, 2);
    mru.remove(3);
    try std.testing.expectEqual(@as(?u64, 1), mru.previous(2));
}

test "TabMru is independent of visual order" {
    var mru: TabMru = .{};
    defer mru.deinit(std.testing.allocator);

    try mru.activate(std.testing.allocator, 9);
    try mru.activate(std.testing.allocator, 4);
    try std.testing.expectEqual(@as(?u64, 9), mru.previous(4));
}
