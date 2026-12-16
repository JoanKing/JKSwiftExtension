//
//  JKPastedTextField.swift
//  JKSwiftExtension
//
//  Created by 小冲冲 on 2023/10/12.
//

import UIKit

public class JKPastedTextField: UITextField {
    /// 是否正在复制
    public var isPasting = false
    
    public override func paste(_ sender: Any?) {
        isPasting = true
        super.paste(sender)
        // 注意：不能在 super.paste 之后立即复位。
        // iOS 16+ 剪贴板读取/系统粘贴确认可能异步完成，此时 shouldChangeCharactersIn 还没执行；
        // 标记应保留到 inputRestrictions 处理粘贴内容时再复位。
    }
    
    /// 现代系统编辑菜单/键盘预测栏可能走 UIPasteConfigurationSupporting 入口
    public override func paste(itemProviders: [NSItemProvider]) {
        isPasting = true
        super.paste(itemProviders: itemProviders)
    }
}
