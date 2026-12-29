// 產生 App icon：swift tools/make-icon.swift [星期] [日期] [輸出.png]
// 圖檔本身是不透明的滿版方形，圓角由 iOS 套用（自帶圓角或透明會出現黑角，且無法上架）。
import AppKit

let args = CommandLine.arguments
let weekday = args.count > 1 ? args[1] : "星期二"
let day = args.count > 2 ? args[2] : "29"
let output = args.count > 3 ? args[3] : "AppleCalendar/Assets.xcassets/AppIcon.appiconset/AppIcon.png"

let side = 1024
let context = CGContext(
    data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
context.fill(CGRect(x: 0, y: 0, width: side, height: side))

/// 以字形實際外框置中；centerY 由下往上。
func draw(_ text: String, font: NSFont, color: CGColor, centerY: CGFloat) {
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [
        .font: font, NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
    ]))
    context.textPosition = .zero
    let box = CTLineGetImageBounds(line, context)
    context.textPosition = CGPoint(x: CGFloat(side) / 2 - box.midX, y: centerY - box.midY)
    CTLineDraw(line, context)
}

draw(weekday, font: NSFont(name: "PingFangTC-Medium", size: 176) ?? .systemFont(ofSize: 176, weight: .medium),
     color: CGColor(srgbRed: 1, green: 0x3B / 255, blue: 0x30 / 255, alpha: 1), centerY: 800)
draw(day, font: .systemFont(ofSize: 640, weight: .regular),
     color: CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1), centerY: 408)

let png = NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
try png.write(to: URL(fileURLWithPath: output))
