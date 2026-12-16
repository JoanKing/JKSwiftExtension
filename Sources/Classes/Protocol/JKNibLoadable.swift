//
//  NibLoadable.swift
//  JKLive
//
//  Created by 王冲 on 2020/7/23.
//  Copyright © 2020 王冲. All rights reserved.
//

import Foundation
import UIKit

public protocol JKNibLoadable {
}

// MARK: - 一、继承于UIView的才可以使用该协议的扩展
public extension JKNibLoadable where Self: UIView {
    
    // MARK: 1.1、加载xib视图
    /// 加载xib视图
    /// - Parameter nibName: xib名字
    /// - Returns: 返回视图
    static func loadFromNib(_ nibName: String? = nil) -> Self {
        let loadName = nibName ?? String(describing: self)
        // 依次在当前类所在 Bundle（framework/SPM）和主 Bundle 中查找，避免只能加载主工程 xib
        for bundle in [Bundle(for: Self.self), Bundle.main] {
            if let views = bundle.loadNibNamed(loadName, owner: nil, options: nil),
               let view = views.first(where: { $0 is Self }) as? Self {
                return view
            }
        }
        fatalError("JKNibLoadable: 无法在 Bundle 中找到名为 \(loadName) 且类型为 \(Self.self) 的 xib")
    }
}
