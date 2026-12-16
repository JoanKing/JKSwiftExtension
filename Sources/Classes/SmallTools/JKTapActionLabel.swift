//
//  JKTapActionLabel.swift
//  JKSwiftExtension
//
//  Created by IronMan on 2021/1/8.
//

import UIKit

public class JKTapActionLabel: UIView {

    @objc var attString: NSMutableAttributedString = NSMutableAttributedString(string: "输入字符串为空")
    @objc var rectFrame: CTFrame?
    @objc var startIndex: String?
    @objc var endIndex: String?
    @objc var reactfunc: () -> () = {}
    @objc var tapStringArray: Array<NSString>! = Array()
    @objc var reactFunctionArray: Array<Any>! = Array()
    
    public override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        context.textMatrix = CGAffineTransform.identity
        context.translateBy(x: 0, y: rect.size.height)
        context.scaleBy(x: 1, y: -1)
        let path = CGMutablePath()
        path.addRect(rect)
        let frameSetter = CTFramesetterCreateWithAttributedString(attString)
        let frame = CTFramesetterCreateFrame(frameSetter, CFRangeMake(0, attString.length), path, nil)
        rectFrame = frame
        CTFrameDraw(frame, context)
    }
    
    @objc public func setText(_ textString: NSMutableAttributedString) {
        attString = textString
        setNeedsDisplay()
    }
    
    @objc public func tap(string: String, with Action: @escaping ()->()) {
        tapStringArray.append(string as NSString)
        reactFunctionArray.append(Action)
    }
    
    @objc public override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        // 未绘制、没有文本行或索引字符串非法时不能强解包
        guard let touch = touches.first, let frame = rectFrame else { return }
        var location = touch.location(in: self)
        let lines = CTFrameGetLines(frame)
        let lineCounts = CFArrayGetCount(lines)
        guard lineCounts > 0 else { return }
        var lineOrigins = [CGPoint](repeating: CGPoint.zero, count: lineCounts)
        CTFrameGetLineOrigins(frame, CFRangeMake(0, 0), &lineOrigins)
        let path = CTFrameGetPath(frame)
        let rect = path.boundingBox
        var line: CTLine?
        var lineOrigin = CGPoint.zero
        for j in 0..<lineCounts {
            let origin = lineOrigins[j]
            let y = rect.origin.y + rect.size.height - origin.y
            if (location.y <= y) && (location.x >= origin.x) {
                line = unsafeBitCast( CFArrayGetValueAtIndex(lines, j) , to: CTLine.self)
                lineOrigin = origin
                break
            }
        }
        guard let tappedLine = line else { return }
        location.x = location.x - lineOrigin.x
        let index = CTLineGetStringIndexForPosition(tappedLine, location)
        if let start = startIndex, let end = endIndex,
           let startIndexValue = Int(start), let endIndexValue = Int(end),
           startIndexValue <= index, index <= endIndexValue {
                reactfunc()
        }
        for (i, tapString) in (tapStringArray ?? []).enumerated() {
            guard let functions = reactFunctionArray, i < functions.count else { break }
            let range = (attString.string as NSString).range(of: tapString as String)
            if range.length > 0, index >= CFIndex(range.location), index <= CFIndex(range.location + range.length) {
                if let action = functions[i] as? () -> Void {
                    action()
                }
            }
        }
    }
}
