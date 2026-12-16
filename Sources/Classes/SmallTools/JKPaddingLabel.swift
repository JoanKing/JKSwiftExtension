//
//  JKPaddingLabel.swift
//  JKSwiftExtension
//
//  Created by IronMan on 2021/2/26.
//

import UIKit

// MARK: - 具有内边距的Label 
public class JKPaddingLabel : UILabel {
    
    private var padding = UIEdgeInsets.zero
    
    public var paddingLeft: CGFloat {
        get { return padding.left }
        set {
            padding.left = newValue
            paddingDidChange()
        }
    }
    
    public var paddingRight: CGFloat {
        get { return padding.right }
        set {
            padding.right = newValue
            paddingDidChange()
        }
    }
    
    public var paddingTop: CGFloat {
        get { return padding.top }
        set {
            padding.top = newValue
            paddingDidChange()
        }
    }
    
    public var paddingBottom: CGFloat {
        get { return padding.bottom }
        set {
            padding.bottom = newValue
            paddingDidChange()
        }
    }
    
    /// 内边距变化后需要重新绘制并刷新固有尺寸
    private func paddingDidChange() {
        setNeedsDisplay()
        invalidateIntrinsicContentSize()
    }
    
    public override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: padding))
    }
    
    public override func textRect(forBounds bounds: CGRect, limitedToNumberOfLines numberOfLines: Int) -> CGRect {
        let insets = self.padding
        var rect = super.textRect(forBounds: bounds.inset(by: insets), limitedToNumberOfLines: numberOfLines)
        rect.origin.x -= insets.left
        rect.origin.y -= insets.top
        rect.size.width += (insets.left + insets.right)
        rect.size.height += (insets.top + insets.bottom)
        return rect
    }
}
