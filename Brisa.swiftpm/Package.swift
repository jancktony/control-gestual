// swift-tools-version: 5.9
import PackageDescription
import AppleProductTypes

let package = Package(
    name: "Brisa",
    platforms: [.iOS("16.0")],
    products: [
        .iOSApplication(
            name: "Brisa", targets: ["AppModule"],
            bundleIdentifier: "co.brisa.lector",
            displayVersion: "0.2.1", bundleVersion: "3",
            appIcon: .placeholder(icon: .star),
            accentColor: .presetColor(.green),
            supportedDeviceFamilies: [.phone],
            supportedInterfaceOrientations: [.portrait],
            capabilities: [.camera(purposeString: "Brisa detecta tu mano para desplazar páginas. Procesa el vídeo en el dispositivo sin guardarlo.")]
        )
    ],
    targets: [.executableTarget(name:"AppModule",path:".",resources:[.copy("Scenes")])]
)
