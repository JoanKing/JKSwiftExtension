//
//  ScreenShieldView.swift
//  JKSwiftExtension
//
//  Created by 王冲 on 2024/3/19.
//

import UIKit

/// 屏蔽 [录屏, 截屏] 的视图（放在其上子视图都会被屏蔽截图）
public class JKScreenShieldView: UIView {
    
    private var safetyZone: UIView?
    /// 自定义安全容器；系统私有结构变化时可由调用方注入替代实现
    private var customSafetyZoneView: UIView?
    /// 是否成功获取系统安全画布；为 false 时说明当前系统版本私有视图结构已变化，防护可能失效
    public private(set) var isScreenCaptureProtected: Bool = false
    
    override public init(frame: CGRect) {
        super.init(frame: frame)
        
        setup()
    }
    
    public init() {
        super.init(frame: .zero)
        
        setup()
    }
    
    /// 使用自定义安全容器初始化
    /// - Parameter safetyZoneView: 具备截屏/录屏屏蔽能力的安全容器；调用方需自行保证其防护能力
    public init(safetyZoneView: UIView) {
        self.customSafetyZoneView = safetyZoneView
        super.init(frame: .zero)
        
        setup()
    }
    
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override public func addSubview(_ view: UIView) {
        guard let safe = safetyZone, view != safetyZone else {
            super.addSubview(view)
            return
        }
        safe.addSubview(view)
    }
    
    /// 在指定视图下方插入子视图
    override public func insertSubview(_ view: UIView, belowSubview siblingSubview: UIView) {
        // sibling 必须确实是 safetyZone 的直接子视图，否则转发过去会触发 “not a subview” 崩溃
        guard let safe = safetyZone, view != safetyZone,
              siblingSubview !== safetyZone, siblingSubview.superview === safe else {
            super.insertSubview(view, belowSubview: siblingSubview)
            return
        }
        safe.insertSubview(view, belowSubview: siblingSubview)
    }
    
    /// 在指定视图上方插入子视图
    override public func insertSubview(_ view: UIView, aboveSubview siblingSubview: UIView) {
        guard let safe = safetyZone, view != safetyZone,
              siblingSubview !== safetyZone, siblingSubview.superview === safe else {
            super.insertSubview(view, aboveSubview: siblingSubview)
            return
        }
        safe.insertSubview(view, aboveSubview: siblingSubview)
    }
    
    /// 在指定索引处插入子视图
    override public func insertSubview(_ view: UIView, at index: Int) {
        // self 的索引体系比 safetyZone 多一个 safetyZone 自身，索引越界时回退到父类
        guard let safe = safetyZone, view != safetyZone,
              index >= 0, index <= safe.subviews.count else {
            super.insertSubview(view, at: index)
            return
        }
        safe.insertSubview(view, at: index)
    }
    
    /// 交换两个子视图的位置
    override public func exchangeSubview(at index1: Int, withSubviewAt index2: Int) {
        guard let safe = safetyZone,
              index1 >= 0, index1 < safe.subviews.count,
              index2 >= 0, index2 < safe.subviews.count else {
            super.exchangeSubview(at: index1, withSubviewAt: index2)
            return
        }
        safe.exchangeSubview(at: index1, withSubviewAt: index2)
    }
    
    /// 将某个子视图移至最前面
    override public func bringSubviewToFront(_ view: UIView) {
        guard let safe = safetyZone, view != safetyZone, view.superview === safe else {
            super.bringSubviewToFront(view)
            return
        }
        safe.bringSubviewToFront(view)
    }
    
    /// 将某个子视图移至最后面
    override public func sendSubviewToBack(_ view: UIView) {
        guard let safe = safetyZone, view != safetyZone, view.superview === safe else {
            super.sendSubviewToBack(view)
            return
        }
        safe.sendSubviewToBack(view)
    }
    
    private func setup() {
        // 方案一：直接给当前视图/安全区域的 CALayer 设置私有截屏屏蔽标记，不依赖 UITextField 内部结构
        if enableLayerCaptureProtection(on: layer) {
            isScreenCaptureProtected = true
        }
        
        if let customSafetyZoneView = customSafetyZoneView {
            safetyZone = customSafetyZoneView
            isScreenCaptureProtected = true
        } else {
            safetyZone = createSafetyZoneView() ?? UIView()
        }
        
        guard let safetyZone = self.safetyZone else {
            return
        }
        // 方案二：安全区容器本身也尝试设置层级别的截屏屏蔽标记
        if enableLayerCaptureProtection(on: safetyZone.layer) {
            isScreenCaptureProtected = true
        }
        safetyZone.translatesAutoresizingMaskIntoConstraints = false
        addSubview(safetyZone)
        safetyZone.setContentHuggingPriority(.defaultLow, for: .vertical)
        safetyZone.setContentHuggingPriority(.defaultLow, for: .horizontal)
        safetyZone.setContentCompressionResistancePriority(.defaultHigh, for: .vertical)
        safetyZone.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)
        
        NSLayoutConstraint.activate([
            safetyZone.topAnchor.constraint(equalTo: self.topAnchor),
            safetyZone.leadingAnchor.constraint(equalTo: self.leadingAnchor),
            safetyZone.trailingAnchor.constraint(equalTo: self.trailingAnchor),
            safetyZone.bottomAnchor.constraint(equalTo: self.bottomAnchor)
        ])
    }
    
    /// 通过 CALayer 的私有 `disableUpdateMask` 标记隐藏视图内容，失败时返回 false
    /// - Parameter layer: 需要屏蔽的目标图层
    private func enableLayerCaptureProtection(on layer: CALayer) -> Bool {
        let propertyName = "disableUpdateMask"
        guard layer.responds(to: NSSelectorFromString(propertyName)) else { return false }
        layer.setValue(NSNumber(value: (1 << 1) | (1 << 4)), forKey: propertyName)
        return true
    }
    
    /// 设置安全区域视图
    /// - Warning: 依赖 UITextField 内部私有 subviews 结构，系统升级后可能失效；当前实现同时尝试了 CALayer 层级标记，建议监听 `isScreenCaptureProtected`
    private func createSafetyZoneView() -> UIView? {
        
        let textField = UITextField()
        textField.isSecureTextEntry = true
        // 优先查找画布视图，避免直接依赖 subviews.first 的顺序
        let canvasView = textField.subviews.first(where: { String(describing: type(of: $0)).lowercased().contains("canvas") })
            ?? textField.subviews.first
        guard let canvasView = canvasView else {
            #if DEBUG
            debugPrint("⚠️ JKScreenShieldView: 无法获取安全画布，当前系统可能已修改 UITextField 内部结构，防截屏可能失效")
            #endif
            return nil
        }
        isScreenCaptureProtected = true
        canvasView.subviews.forEach { $0.removeFromSuperview() }
        canvasView.isUserInteractionEnabled = true
        
        return canvasView
    }
}
