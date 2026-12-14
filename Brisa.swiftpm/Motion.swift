import Foundation

enum Swipe: String {
    case up = "Arriba", down = "Abajo", left = "Izquierda", right = "Derecha"
}

struct Motion {
    var distance = 0.15
    private var start: CGPoint?
    private var first = 0.0, last = 0.0, until = 0.0
    private var count = 0
    mutating func sample(_ point: CGPoint?, at time: Double) -> Swipe? {
        guard let point, time >= until else { start = nil; return nil }
        defer { last = time }
        guard let base = start, time - first <= 0.8, time - last <= 0.3 else {
            start = point
            first = time
            count = 1
            return nil
        }
        count += 1
        let x = point.x - base.x, y = point.y - base.y
        let h = abs(x), v = abs(y)
        guard count >= 3, time - first >= 0.1, max(h,v) >= distance,
              max(h,v) > 1.45 * min(h,v) else { return nil }
        start = nil
        until = time + 0.9
        // Vision measures y from the bottom of the mirrored upright frame.
        return h > v ? (x > 0 ? .right : .left) : (y > 0 ? .up : .down)
    }
}

struct Book {
    var index = 0
    mutating func turn(_ direction: Swipe) {
        switch direction {
        case .up: index += 1
        case .down: index -= 1
        case .left: index = (index/3 + 1)*3
        case .right: index = (index/3 - 1)*3
        }
        index = (index + stories.count) % stories.count
    }
}
