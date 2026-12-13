import SwiftUI
import Vision
import AVFoundation
import WebKit

@main
struct BrisaApp: App {
    var body: some Scene { WindowGroup { Reader() } }
}

struct Browser: UIViewRepresentable {
    let web: WKWebView
    func makeUIView(context: Context) -> WKWebView { web }
    func updateUIView(_ view: WKWebView, context: Context) {}
}

struct Reader: View {
    @Environment(\.scenePhase) var phase
    @StateObject private var hand = Hand()
    @State private var address = ""
    @State private var web = WKWebView()
    @FocusState private var writing: Bool
    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Image(systemName: "wind").foregroundColor(.mint)
                Text("Brisa").font(.title2.bold())
                Spacer()
                Button(hand.running ? "Detener" : "Activar gestos") {
                    writing = false
                    if hand.running { hand.stop() } else { hand.start(web) }
                }.buttonStyle(.borderedProminent).tint(.teal)
            }.padding(.horizontal)
            TextField("Dirección web", text: $address)
                .focused($writing).keyboardType(.URL).textInputAutocapitalization(.never)
                .autocorrectionDisabled().submitLabel(.go)
                .textFieldStyle(.roundedBorder).padding(.horizontal)
                .onSubmit {
                    let s = address.trimmingCharacters(in: .whitespacesAndNewlines)
                    if let url = URL(string: s.contains("://") ? s : "https://" + s),
                       url.scheme == "https", url.host != nil {
                        web.load(URLRequest(url: url))
                    } else { hand.message = "Usa una dirección HTTPS válida" }
                }
            Browser(web: web).overlay(alignment: .trailing) {
                if hand.present {
                    Image(systemName: "hand.raised").foregroundColor(.mint)
                        .padding(8).background(.black.opacity(0.65), in: Circle())
                        .padding(10).allowsHitTesting(false)
                }
            }
            HStack {
                Button("Atrás") { web.goBack() }
                Spacer()
                Text(hand.message).font(.caption)
                Spacer()
                Button("Avanzar") { web.goForward() }
            }.padding(.horizontal).padding(.bottom,8)
        }.onAppear {
            if web.url == nil {
                web.loadHTMLString("""
                <meta name="viewport" content="width=device-width,initial-scale=1">
                <style>body{margin:0;font:19px system-ui;color:#bfffe2;background:#123431}section{padding:15vw 9vw;height:74vh}section:nth-child(2){background:#204946}h1{font-size:40px}</style>
                <section>01 / 03<h1>Lectura sin tocar la pantalla</h1>Activa los gestos y muestra la palma a la cámara frontal. Cuando aparezca la manito, mueve la mano hacia arriba.</section>
                <section>02 / 03<h1>Vuelve al inicio</h1>Mueve la mano hacia abajo para volver o hacia arriba para seguir leyendo.</section>
                <section>03 / 03<h1>Explora la web</h1>Escribe una dirección arriba. Mueve la mano a la derecha para volver en el historial y a la izquierda para avanzar.</section>
                """, baseURL:nil)
            }
        }.onChange(of: phase) { if $0 != .active { hand.stop() } }
        .onChange(of: writing) { if $0 { hand.stop() } }
    }
}

final class Hand: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    @Published var running = false
    @Published var present = false
    @Published var message = "Cámara apagada"
    private let queue = DispatchQueue(label:"brisa.vision")
    private let request = VNDetectHumanHandPoseRequest()
    private var session: AVCaptureSession?
    private var next = 0.0, until = 0.0, lastGesture = 0.0, startTime = 0.0
    private var origin: CGPoint?
    private var count = 0
    private weak var browser: WKWebView?
    private var ticket = 0
    private var current = 0

    func start(_ web: WKWebView) {
        if AVCaptureDevice.authorizationStatus(for:.video) == .notDetermined {
            AVCaptureDevice.requestAccess(for:.video) { granted in
                DispatchQueue.main.async { self.message = granted ? "Pulsa Activar gestos" : "Sin permiso de cámara" }
            }
            return
        }
        guard AVCaptureDevice.authorizationStatus(for:.video) == .authorized else {
            message = "Habilita cámara en Ajustes"; return
        }
        browser = web
        running = true
        message = "Buscando tu mano"
        ticket += 1
        let id = ticket
        queue.async {
            self.current = id
            let capture = AVCaptureSession()
            let output = AVCaptureVideoDataOutput()
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera,for:.video,position:.front),
                  let input = try? AVCaptureDeviceInput(device:device),
                  capture.canAddInput(input) else { self.fail(id);return }
            capture.addInput(input)
            if capture.canSetSessionPreset(.vga640x480) { capture.sessionPreset = .vga640x480 }
            output.alwaysDiscardsLateVideoFrames = true
            output.setSampleBufferDelegate(self,queue:self.queue)
            guard capture.canAddOutput(output) else {self.fail(id);return}
            capture.addOutput(output)
            guard let c = output.connection(with:.video), c.isVideoMirroringSupported,
                  c.isVideoOrientationSupported else {self.fail(id);return}
            c.videoOrientation = .portrait
            c.automaticallyAdjustsVideoMirroring = false
            c.isVideoMirrored = true
            self.origin = nil
            self.next = 0
            self.until = 0
            self.request.maximumHandCount = 1
            self.lastGesture = ProcessInfo.processInfo.systemUptime
            self.session = capture
            capture.startRunning()
            if !capture.isRunning { self.fail(id) }
        }
    }

    func stop() {
        ticket += 1
        running = false
        present = false
        message = "Cámara apagada"
        queue.async { self.session?.stopRunning();self.session = nil }
    }
    private func fail(_ id:Int) {
        DispatchQueue.main.async {
            if self.ticket == id { self.stop();self.message = "Cámara no disponible" }
        }
    }
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        let now = ProcessInfo.processInfo.systemUptime
        let id = current
        guard now >= next, session?.outputs.first === output else { return }
        if now-lastGesture > 120 {
            DispatchQueue.main.async { if self.ticket == id { self.stop() } }
            return
        }
        next = now + 0.5
        do {
            try VNImageRequestHandler(cmSampleBuffer:sampleBuffer,orientation:.up,options:[:]).perform([request])
            guard let obs = request.results?.first, let point = try? obs.recognizedPoint(.middleMCP),
                  point.confidence > 0.55 else {
                origin = nil
                DispatchQueue.main.async {
                    if self.ticket == id {self.present = false;self.message = "Buscando tu mano"}
                }
                return
            }
            next = now + 0.083
            let p = point.location
            DispatchQueue.main.async { if self.ticket == id {self.present = true;self.message = "Mano detectada"} }
            guard now > until else {return}
            guard let base = origin, now-startTime < 0.75 else {
                origin = p;startTime = now;count = 1;return
            }
            count += 1
            let dx = p.x-base.x, dy = p.y-base.y
            let horizontal = abs(dx)>abs(dy)
            guard count >= 3, max(abs(dx),abs(dy)) > 0.15,
                  max(abs(dx),abs(dy)) > 1.45*min(abs(dx),abs(dy)) else { return }
            lastGesture = now
            origin = nil
            until = now+0.9
            DispatchQueue.main.async {
                guard self.ticket == id, let web = self.browser else {return}
                if horizontal {
                    if dx > 0 { web.goBack() } else { web.goForward() }
                } else {
                    let s = web.scrollView
                    let y = s.contentOffset.y + (dy>0 ? 0.78 : -0.78)*s.bounds.height
                    s.setContentOffset(CGPoint(x:s.contentOffset.x,y:max(0,min(y,s.contentSize.height-s.bounds.height))),animated:true)
                }
            }
        } catch {fail(id)}
    }
}
