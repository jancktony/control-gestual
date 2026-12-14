import Foundation
@main struct Test {
    static func main() {
        for (x,y,result) in [(1,0,Swipe.right),(-1,0,.left),(0,1,.up),(0,-1,.down)] {
            var m = Motion()
            func point(_ d: Double) -> CGPoint { CGPoint(x:0.5+Double(x)*d,y:0.5+Double(y)*d) }
            precondition(m.sample(point(0),at:0) == nil)
            precondition(m.sample(point(0.1),at:0.12) == nil)
            precondition(m.sample(point(0.2),at:0.24) == result)
            for i in 3...9 { precondition(m.sample(point(0.2-Double(i)*0.03),at:Double(i)*0.1) == nil) }
            precondition(m.sample(point(0),at:2) == nil)
            precondition(m.sample(point(0.1),at:2.1) == nil)
            precondition(m.sample(nil,at:2.2) == nil)
            precondition(m.sample(point(0.2),at:2.3) == nil)
        }
        var m = Motion()
        for n in 0...6 {
            let x = Double(n)/10
            precondition(m.sample(CGPoint(x:x,y:x),at:x) == nil)
        }
        var b = Book()
        b.turn(.down); precondition(b.index == 11)
        b.turn(.up); precondition(b.index == 0)
        b.turn(.right); precondition(b.index == 9)
        b.turn(.left); precondition(b.index == 0)
        for i in stories.indices {precondition(FileManager.default.fileExists(atPath:"Brisa.swiftpm/Scenes/route\(i).jpg"))}
        print("Pruebas OK: cuatro direcciones, bloqueo de retorno, pérdida de mano, diagonal y lectura")
    }
}
