//
//  UIGestureRecognizer+Extension.swift
//  JKSwiftExtension
//
//  Created by IronMan on 2021/1/12.
//

import Foundation
import UIKit

/// 弱持有 owner，供手势闭包回调使用，避免 owner 被手势闭包强引用
private final class JKWeakOwnerBox {
    weak var owner: AnyObject?
    init(owner: AnyObject) {
        self.owner = owner
    }
}

@objc public extension UIGestureRecognizer {
    
    private struct AssociateKeys {
        static var funcName: UInt8 = 0
        static var closure: UInt8 = 0
    }
    
    /// 方法名称(用于自定义)
    var funcName: String {
        get {
            if let obj = objc_getAssociatedObject(self, &AssociateKeys.funcName) as? String {
                return obj
            }
            let string = String(describing: self.classForCoder)
            objc_setAssociatedObject(self, &AssociateKeys.funcName, string, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            return string
        }
        set {
            objc_setAssociatedObject(self, &AssociateKeys.funcName, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
    }
    
    /// 闭包回调
    /// - Note: closure 会被手势对象持有，闭包内捕获外部对象时请使用 `[weak self]`，避免循环引用
    func addAction(_ closure: @escaping (UIGestureRecognizer) -> Void) {
        setActionClosure(closure)
    }
    
    /// 弱引用 owner 的闭包回调
    /// - Parameters:
    ///   - owner: 弱引用的 owner；owner 释放后不会触发回调
    ///   - handler: 回调，owner 参数为弱引用后的目标对象；不要在 handler 内再次强捕获 owner
    /// - Note: 该重载用于避免 `view -> gesture -> closure -> view` 循环引用
    func addAction(owner: AnyObject, handler: @escaping (_ owner: AnyObject?, _ recognizer: UIGestureRecognizer) -> Void) {
        let box = JKWeakOwnerBox(owner: owner)
        let closure: (UIGestureRecognizer) -> Void = { recognizer in
            guard let owner = box.owner else { return }
            handler(owner, recognizer)
        }
        setActionClosure(closure)
    }
    
    /// 移除已添加的闭包回调和 target-action
    func removeAction() {
        objc_setAssociatedObject(self, &AssociateKeys.closure, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        removeTarget(self, action: #selector(p_invoke))
    }
    
    private func setActionClosure(_ closure: @escaping (UIGestureRecognizer) -> Void) {
        let isFirstAction = objc_getAssociatedObject(self, &AssociateKeys.closure) == nil
        objc_setAssociatedObject(self, &AssociateKeys.closure, closure, .OBJC_ASSOCIATION_COPY_NONATOMIC)
        // 重复调用只更新闭包，避免重复添加 target
        if isFirstAction {
            addTarget(self, action: #selector(p_invoke))
        }
    }
    
    private func p_invoke() {
        if let closure = objc_getAssociatedObject(self, &AssociateKeys.closure) as? ((UIGestureRecognizer) -> Void) {
            closure(self)
        }
    }
}
