// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

// swift-tools-version: 5.9
import PackageDescription
import CompilerPluginSupport

let package = Package(
    name: "SekaiKit",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v18), .macCatalyst(.v18), .macOS(.v15), .visionOS(.v2), .watchOS(.v11)
    ],
    products: [
        .library(name: "SekaiKit", targets: ["SekaiKit"]),
        .library(name: "SekaiKitMacro", targets: ["SekaiKitMacro"]),
        .library(name: "SekaiKitMCP", targets: ["SekaiKitMCP"]),
        .executable(name: "sekai-mcp", targets: ["SekaiMCPServer"])
    ],
    dependencies: [
        .package(url: "https://github.com/modelcontextprotocol/swift-sdk.git", from: "1.0.0"),
        .package(path: "Packages/SekaiModelImporter"),
        .package(url: "https://github.com/apple/swift-protobuf", from: "1.38.1"),
        .package(url: "https://github.com/Alamofire/Alamofire", from: "5.10.2"),
        .package(url: "https://github.com/SwiftyJSON/SwiftyJSON", from: "5.0.2"),
        .package(url: "https://github.com/swift-library/swift-gyb", revision: "a024080b44e9546715a3dc72bb2d57a9463cde97"),
        .package(url: "https://github.com/apple/swift-syntax.git", from: "509.0.0"),
    ],
    targets: [
        .target(name: "SekaiKitMCP", dependencies: ["SekaiKit", .product(name: "MCP", package: "swift-sdk")], path: "Sources/SekaiKitMCP"),
        .executableTarget(name: "SekaiMCPServer", dependencies: ["SekaiKitMCP", .product(name: "MCP", package: "swift-sdk")], path: "Sources/SekaiMCPServer"),
        .testTarget(name: "SekaiKitMCPTests", dependencies: ["SekaiKitMCP", "SekaiKit", .product(name: "MCP", package: "swift-sdk")], path: "Tests/SekaiKitMCPTests"),
        .target(
            name: "SekaiKit",
            dependencies: [
                .product(name: "SekaiModelImporter", package: "SekaiModelImporter"),
                "Alamofire",
                "SwiftyJSON",
                "SekaiKitMacro",
                .product(name: "SwiftProtobuf", package: "swift-protobuf")
            ],
            path: "SekaiKit/",
            resources: [
                .process("Localizable.xcstrings"),
                .process("Resources")
            ],
            plugins: [
                .plugin(name: "GybPlugin", package: "swift-gyb"),
                .plugin(name: "SwiftProtobufPlugin", package: "swift-protobuf")
            ]
        ),

        .target(
            name: "SekaiKitMacro",
            dependencies: ["SekaiKitMacroMacros"],
            path: "SekaiKitMacro/",
        ),

        .macro(
            name: "SekaiKitMacroMacros",
            dependencies: [
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax")
            ],
            path: "SekaiKitMacroMacros/",
        ),

        .testTarget(
            name: "SekaiKitTests",
            dependencies: ["SekaiKit", "SwiftyJSON", .product(name: "SwiftProtobuf", package: "swift-protobuf")]
        ),

//        .testTarget(
//            name: "SekaiKitMacroTests",
//            dependencies: [
//                "SekaiKitMacroMacros",
//                .product(name: "SwiftMacrosTestSupport", package: "swift-syntax"),
//            ]
//        ),
    ]
)

/*
 
 // swift-tools-version: 6.2
 // The swift-tools-version declares the minimum version of Swift required to build this package.
 
 import PackageDescription
 import CompilerPluginSupport
 
 let package = Package(
 name: "DoriKit",
 platforms: [.iOS(.v17), .macCatalyst(.v17), .macOS(.v14), .visionOS(.v1), .watchOS(.v10)],
 products: [
 .library(name: "DoriKit", type: .dynamic, targets: ["DoriKit"])
 ],
 dependencies: [
 .package(url: "https://github.com/Alamofire/Alamofire", from: "5.10.2"),
 .package(url: "https://github.com/SwiftyJSON/SwiftyJSON", from: "5.0.2"),
 .package(url: "https://github.com/swift-library/swift-gyb", from: "0.0.1"),
 .package(url: "https://github.com/swiftlang/swift-syntax", from: "601.0.1")
 ],
 targets: [
 .target(
 name: "DoriKit",
 dependencies: [
 "Alamofire",
 "SwiftyJSON",
 "DoriKitMacros",
 .product(name: "SwiftSyntax", package: "swift-syntax"),
 .product(name: "SwiftDiagnostics", package: "swift-syntax"),
 .product(name: "SwiftOperators", package: "swift-syntax"),
 .product(name: "SwiftParser", package: "swift-syntax"),
 .product(name: "SwiftParserDiagnostics", package: "swift-syntax"),
 .product(name: "SwiftLexicalLookup", package: "swift-syntax"),
 .product(name: "SwiftIDEUtils", package: "swift-syntax"),
 .product(name: "SwiftSyntaxBuilder", package: "swift-syntax")
 ],
 path: "DoriKit/",
 resources: [
 .process("Localizable.xcstrings")
 ],
 swiftSettings: [
 .unsafeFlags(["-enable-experimental-feature", "SymbolLinkageMarkers"]),
 .unsafeFlags(["-enable-experimental-feature", "BuiltinModule"]),
 .unsafeFlags(["-enable-experimental-feature", "ClosureBodyMacro"])
 ],
 plugins: [
 .plugin(name: "Gyb", package: "swift-gyb")
 ]
 ),
 .macro(
 name: "DoriKitMacros",
 dependencies: [
 .product(name: "SwiftSyntax", package: "swift-syntax"),
 .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
 .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
 .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
 .product(name: "SwiftDiagnostics", package: "swift-syntax")
 ],
 path: "DoriKitMacros/"
 )
 ]
 )
 
 */
