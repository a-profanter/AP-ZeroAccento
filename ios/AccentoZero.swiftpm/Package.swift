// swift-tools-version: 5.9

// Accento Zero – iOS-App als Xcode App Playground (direkt in Xcode öffnen)
import PackageDescription
import AppleProductTypes

let package = Package(
    name: "Accento Zero",
    platforms: [
        .iOS("17.0")
    ],
    products: [
        .iOSApplication(
            name: "Accento Zero",
            targets: ["AppModule"],
            bundleIdentifier: "com.aprofanter.accentozero",
            teamIdentifier: "",
            displayVersion: "1.0",
            bundleVersion: "1",
            appIcon: .placeholder(icon: .mic),
            accentColor: .presetColor(.blue),
            supportedDeviceFamilies: [
                .phone
            ],
            supportedInterfaceOrientations: [
                .portrait
            ],
            capabilities: [
                .microphone(purposeString: "Accento Zero usa il microfono per misurare la tua pronuncia.")
            ],
            appCategory: .education
        )
    ],
    targets: [
        .executableTarget(
            name: "AppModule",
            path: "."
        )
    ],
    swiftLanguageVersions: [.v5]
)
