import SwiftUI
import Vision
import AVFoundation
import WebKit

@main struct BrisaApp: App {
    var body: some Scene { WindowGroup { Reader() } }
}

struct Browser: UIViewRepresentable {
    let web: WKWebView
    func makeUIView(context: Context) -> WKWebView { web }
    func updateUIView(_ view: WKWebView, context: Context) {}
}

struct RoutePage: View {
    let index: Int
    let swipe: (Swipe) -> Void
    private var art: UIImage? {
        #if SWIFT_PACKAGE
        let bundle = Bundle.module
        #else
        let bundle = Bundle.main
        #endif
        guard let path = bundle.path(forResource:"route\(index)",ofType:"jpg",inDirectory:"Scenes") else {return nil}
        return UIImage(contentsOfFile:path)
    }
    var body: some View {
        let story = stories[index]
        GeometryReader { size in
            ScrollView {
                VStack(alignment:.leading,spacing:0) {
                    ZStack {
                        if let art {
                            Image(uiImage:art).resizable().scaledToFill()
                                .frame(width:size.size.width,height:size.size.height*0.52).clipped()
                        }
                        LinearGradient(colors:[.black.opacity(0.23),.clear,.black.opacity(0.68)],startPoint:.top,endPoint:.bottom)
                        VStack(alignment:.leading) {
                            HStack {
                                Text("RUTAS DE COLOMBIA").tracking(1.6)
                                Spacer()
                                Text("0\(index/3+1) / 04")
                            }.font(.caption.bold())
                            Spacer()
                            Text(story.title).font(.system(size:34,design:.serif)).minimumScaleFactor(0.75)
                        }.foregroundColor(.white).padding(20)
                    }.frame(width:size.size.width,height:size.size.height*0.52)
                    VStack(alignment:.leading,spacing:10) {
                        Text("\(story.area.uppercased()) · PÁGINA \(index%3+1) DE 3")
                            .font(.caption.bold()).tracking(1).foregroundColor(.teal)
                        Text(story.text).font(.system(.title3,design:.serif)).lineSpacing(5).fixedSize(horizontal:false,vertical:true)
                    }.padding(20)
                }
            }
            .simultaneousGesture(DragGesture(minimumDistance:35).onEnded { event in
                let x = event.translation.width, y = event.translation.height
                if abs(x)>abs(y) { swipe(x<0 ? .left : .right) }
                else if !UIAccessibility.isVoiceOverRunning && size.size.height > 455 &&
                        !UIApplication.shared.preferredContentSizeCategory.isAccessibilityCategory {
                    swipe(y<0 ? .up : .down)
                }
            })
            .accessibilityAction(named:"Página siguiente"){swipe(.up)}
            .accessibilityAction(named:"Página anterior"){swipe(.down)}
        }
    }
}

struct Reader: View {
    @Environment(\.scenePhase) var phase
    @StateObject private var hand = Hand()
    @State private var book = Book()
    @State private var address = ""
    @State private var web = WKWebView()
    @State private var browsing = false
    @State private var settings = false
    @FocusState private var writing: Bool
    @AppStorage("showHand") private var showHand = true
    @AppStorage("distance") private var distance = 15.0
    @AppStorage("timeout") private var timeout = true
    @AppStorage("first") private var first = true
    @State private var help = false
    @State private var invalid = false

    func navigate(_ dir: Swipe) {
        guard !settings && !writing && !help else { return }
        if !browsing {
            withAnimation(.easeOut(duration:0.2)) {book.turn(dir)}
        } else {
            switch dir {
            case .right: web.goBack()
            case .left: web.goForward()
            case .up,.down:
                let s = web.scrollView
                let y = s.contentOffset.y + (dir == .up ? 0.78 : -0.78)*s.bounds.height
                s.setContentOffset(CGPoint(x:s.contentOffset.x,y:max(0,min(y,s.contentSize.height-s.bounds.height))),animated:true)
            }
        }
    }
    func openAddress() {
        let s = address.trimmingCharacters(in:.whitespacesAndNewlines)
        if let url = URL(string:s.contains("://") ? s : "https://"+s),
           url.scheme?.lowercased()=="https", let host = url.host, !host.isEmpty, url.user == nil {
            web.load(URLRequest(url:url))
        } else {invalid=true}
    }
    var body: some View {
        VStack(spacing:0) {
            HStack(spacing:10) {
                Image(systemName:"wind").font(.title2).foregroundColor(.teal)
                Text("Brisa").font(.title2.bold())
                Spacer()
                Button(hand.running ? "Detener" : "Activar gestos") {
                    writing=false
                    if hand.running {hand.stop()}
                    else { hand.start(distance:distance/100, autoPause:timeout) }
                }.buttonStyle(.borderedProminent).buttonBorderShape(.capsule).tint(.teal)
                Button {hand.stop();settings=true} label: {
                    Image(systemName:"slider.horizontal.3").frame(width:38,height:44)
                }.accessibilityLabel("Ajustes")
            }.padding(.horizontal,15).padding(.vertical,6)
            if browsing {
                HStack {
                    TextField("Dirección HTTPS",text:$address)
                        .focused($writing).keyboardType(.URL).textInputAutocapitalization(.never)
                        .autocorrectionDisabled().submitLabel(.go).onSubmit(openAddress)
                        .textFieldStyle(.roundedBorder)
                    Button("Ir"){writing=false;openAddress()}
                }.padding(.horizontal).padding(.bottom,10)
            }
            ZStack(alignment:.trailing) {
                if browsing { Browser(web:web) }
                else { RoutePage(index:book.index,swipe:navigate).id(book.index) }
                if hand.present && showHand {
                    Image(systemName:"hand.raised").font(.system(size:19)).foregroundColor(.mint)
                        .frame(width:35,height:35).background(.black.opacity(0.68),in:Circle())
                        .padding(10).allowsHitTesting(false).transition(.opacity)
                }
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
             .animation(.easeOut(duration:0.17),value:hand.present)
            if !browsing {
                HStack(spacing:4) {
                    ForEach(0..<3,id:\.self) { i in
                        Capsule().fill(i<=book.index%3 ? Color.teal : Color.secondary.opacity(0.16)).frame(height:3)
                    }
                }.padding(.horizontal,18)
            }
            HStack {
                Label("Eco",systemImage:"leaf").foregroundColor(.teal)
                Spacer()
                Text(hand.message).multilineTextAlignment(.center)
                Spacer()
                Button(browsing ? "Lectura" : "Web") {
                    hand.stop();writing=false;browsing.toggle()
                    if !browsing {web.stopLoading();web=WKWebView()}
                }.frame(minWidth:44,minHeight:44)
            }.font(.footnote.weight(.medium)).padding(.horizontal,18)
            if !hand.running {
                Button("Cómo usar la mano"){help=true}.font(.footnote).padding(.bottom,8)
            }
        }
        .tint(.teal)
        .onChange(of:hand.event){_ in navigate(hand.last)}
        .onChange(of:phase){if $0 != .active {hand.stop()}}
        .onChange(of:writing){if $0 {hand.stop()}}
        .onAppear { if first {help=true;first=false} }
        .alert("Dirección no válida",isPresented:$invalid){Button("Aceptar",role:.cancel){}}
        .sheet(isPresented:$help){
            NavigationStack {
                List {
                    Section("Para empezar") {
                        Text("Pulsa Activar gestos y permite la cámara frontal. Con buena luz, mantén la palma visible hasta que aparezca la manito. Muévela y retírala antes de repetir.")
                    }
                    Section("Lectura") {
                        Label("Sube o baja la mano para cambiar de página.",systemImage:"arrow.up.arrow.down")
                        Label("Muévela a un lado para cambiar de destino.",systemImage:"arrow.left.arrow.right")
                    }
                    Section("Web") {
                        Text("Abre una dirección HTTPS y activa los gestos. Sube la mano para seguir leyendo. Muévela a la derecha para volver en el historial o a la izquierda para avanzar.")
                    }
                    Text("Brisa procesa las imágenes en el iPhone. Los gestos solo funcionan en esta app.").font(.footnote)
                }.navigationTitle("Cómo usar Brisa").toolbar {Button("Listo"){help=false}}
            }
        }
        .sheet(isPresented:$settings) {
            NavigationStack {
                Form {
                    Section("Gestos") {
                        Toggle("Mostrar la manito",isOn:$showHand)
                        Text("Recorrido mínimo · \(Int(distance)) %")
                        Slider(value:$distance,in:10...25,step:1)
                        Text("Aumenta el recorrido para evitar movimientos accidentales.").font(.footnote)
                    }
                    Section("Ahorro de batería") {
                        Toggle("Pausar tras 2 min sin gestos",isOn:$timeout)
                        Text("Mientras espera la mano, Brisa analiza hasta dos imágenes por segundo. Pulsa Detener para apagar la cámara.").font(.footnote)
                    }
                    Section("Privacidad") {
                        Text("No se guarda el vídeo. La cámara se apaga al salir de Brisa. Los sitios web que visites usan internet.")
                    }
                }.navigationTitle("Ajustes").toolbar { Button("Listo"){settings=false} }
            }
        }
    }
}

// Capture and Vision stay on one serial queue. UI updates carry the session
// number so that late frames cannot trigger actions after the user stops.
final class Hand: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    @Published var running = false
    @Published var present = false
    @Published var message = "Cámara apagada"
    @Published var event = 0
    var last = Swipe.up
    private let queue = DispatchQueue(label:"brisa.vision",qos:.userInitiated)
    private let request = VNDetectHumanHandPoseRequest()
    private var session: AVCaptureSession?
    private var motion = Motion()
    private var next = 0.0
    private var fastUntil = 0.0
    private var ticket = 0
    private var current = 0
    private var expiry: Timer?
    private var autoPause = true
    private var observers = [NSObjectProtocol]()

    func start(distance:Double, autoPause:Bool) {
        if AVCaptureDevice.authorizationStatus(for:.video) == .notDetermined {
            AVCaptureDevice.requestAccess(for:.video) { granted in
                DispatchQueue.main.async {
                    self.message = granted ? "Pulsa Activar gestos" : "Sin permiso de cámara"
                }
            }
            return
        }
        guard AVCaptureDevice.authorizationStatus(for:.video) == .authorized else {
            message = "Habilita cámara en Ajustes"; return
        }
        running = true
        message = "Buscando tu mano"
        ticket += 1
        let id = ticket
        self.autoPause = autoPause
        resetTimeout()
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
            if device.activeFormat.videoSupportedFrameRateRanges.contains(where: {
                $0.minFrameRate <= 12 && $0.maxFrameRate >= 12
            }) {
                do {
                    try device.lockForConfiguration()
                    defer {device.unlockForConfiguration()}
                    device.activeVideoMinFrameDuration = CMTime(value:1,timescale:12)
                    device.activeVideoMaxFrameDuration = CMTime(value:1,timescale:12)
                } catch { /* Keep the camera's default cadence. */ }
            }
            self.motion = Motion()
            self.motion.distance = distance
            self.next = 0
            self.fastUntil = 0
            self.request.maximumHandCount = 1
            self.session = capture
            for name in [Notification.Name.AVCaptureSessionRuntimeError, .AVCaptureSessionWasInterrupted] {
                let token = NotificationCenter.default.addObserver(forName:name,object:capture,queue:nil) { [weak self] _ in
                    self?.fail(id)
                }
                self.observers.append(token)
            }
            capture.startRunning()
            if !capture.isRunning {self.fail(id)}
        }
    }

    private func resetTimeout() {
        expiry?.invalidate()
        guard autoPause else {return}
        expiry = Timer.scheduledTimer(withTimeInterval:120,repeats:false) { [weak self] _ in
            self?.stop()
            self?.message = "Pausa por inactividad"
        }
    }
    func stop() {
        ticket += 1
        running = false
        present = false
        message = "Cámara apagada"
        expiry?.invalidate()
        queue.async {
            for token in self.observers {NotificationCenter.default.removeObserver(token)}
            self.observers.removeAll()
            self.session?.stopRunning()
            self.session = nil
        }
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
        do {
            try VNImageRequestHandler(cmSampleBuffer:sampleBuffer,orientation:.up,options:[:]).perform([request])
            var point: CGPoint?
            if let obs = request.results?.first, let joint = try? obs.recognizedPoint(.middleMCP),
               joint.confidence > 0.55 {
                point = joint.location
                fastUntil = now+0.4
            }
            next = now + (now < fastUntil ? 0.08 : 0.5)
            let found = point != nil
            let swipe = motion.sample(point,at:now)
            DispatchQueue.main.async {
                guard self.ticket == id else {return}
                if self.present != found {
                    self.present = found
                    self.message = found ? "Mano detectada" : "Buscando tu mano"
                }
                if let swipe {
                    self.resetTimeout()
                    self.last = swipe
                    self.message = swipe.rawValue
                    self.event += 1
                }
            }
        } catch {fail(id)}
    }
}
