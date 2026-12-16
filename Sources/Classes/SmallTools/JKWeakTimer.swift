//
//  WeakTimer.swift
//  JKSwiftExtension
//
//  Created by IronMan on 2020/9/29.
//

// MARK: - 定时器 Timer 的封装
import UIKit

public class JKWeakTimer {
    // MARK: 定时器状态
    public enum State: Int {
        case none = 100
        // 初始化
        case initialization
        // 执行中
        case executing
        // 暂停
        case pause
        // 销毁
        case invalidate
    }
    
    // MARK: - 公开属性
    public var tolerance: TimeInterval? {
        didSet {
            if tolerance != oldValue {
                resetTimerProperties()
            }
        }
    }
    /// 参数
    public var userInfo: Any?
    /// 定时器延迟执行的日期
    public var fireDate: Date? {
        stateLock.lock()
        defer { stateLock.unlock() }
        return _fireDate
    }
    /// 定时器的状态
    public var state: State {
        stateLock.lock()
        defer { stateLock.unlock() }
        return _state
    }
    /// 当前的定时器的状态
    public var isValid: Bool { return state == .executing }
    
    // MARK: - 私有属性
    /// 定时器的状态
    private var _state: State = .none
    /// 定时器延迟执行的日期
    private var _fireDate: Date?
    /// 是否重复执行
    private var isRepeats = false
    /// 时间间隔
    private var timeInterval: TimeInterval = 1.0
    /// 监听对象
    private weak var target: NSObjectProtocol?
    /// 方法
    private var selector: Selector?
    /// 回调
    private var timerCallBack: ((JKWeakTimer) -> Void)?
    /// 定时器
    private var timer: DispatchSourceTimer?
    /// 保护失效标记的锁
    private let stateLock = NSLock()
    /// 是否已失效
    private var _isInvalidated = false
    
    init() {}
    
    deinit {
        invalidate()
    }
}

// MARK: - 公开方法
extension JKWeakTimer {
    // MARK: 启动定时器
    /// 启动定时器
    public func fire() {
        stateLock.lock()
        defer { stateLock.unlock() }
        guard !_isInvalidated, let t = timer, (_state == .initialization || _state == .pause) else { return }
        _fireDate = Date()
        _state = .executing
        // 在锁内完成 resume，避免与 invalidate 并发时出现重复 resume/suspend 不配对
        t.resume()
    }
    
    // MARK: 暂停定时器
    /// 暂停定时器
    public func pause() {
        stateLock.lock()
        defer { stateLock.unlock() }
        guard !_isInvalidated, let t = timer, _state == .executing else { return }
        _state = .pause
        t.suspend()
    }
    
    // MARK: 销毁定时器
    /// 销毁定时器
    public func invalidate() {
        // 线程安全地保证只失效一次
        stateLock.lock()
        if _isInvalidated {
            stateLock.unlock()
            return
        }
        _isInvalidated = true
        if let t = timer, _state != .invalidate {
            /**
             dispatch_suspend 状态下直接释放定时器，会导致定时器崩溃。初始状态，挂起状态，都不能直接调用
             dispatch_source_cancel(timer);调用就会导致app闪退，先调用下 dispatch_resume后再cancel，然后再释放timer
             */
            if _state != .executing {
                t.resume()
            }
            t.cancel()
            timer = nil
            _state = .invalidate
        }
        timerCallBack = nil
        stateLock.unlock()
    }
}

// MARK: - 私有方法
private extension JKWeakTimer {
    // MARK: 初始化定时器
    /// 初始化定时器
    /// - Parameter queue: 执行队列
     func initTimer(_ queue: DispatchQueue? = nil) {
        let newTimer = DispatchSource.makeTimerSource(queue: queue)
        stateLock.lock()
        timer = newTimer
        _state = .initialization
        stateLock.unlock()
        resetTimerProperties()
        newTimer.setEventHandler(handler: {[weak self] in
            guard let weakSelf = self else { return }
            weakSelf.timerCall()
        })
        if let f = fireDate {
            (queue ?? DispatchQueue.global()).asyncAfter(deadline: .now() + f.timeIntervalSinceNow) { [weak self] in
                self?.fire()
            }
        }
    }
    
    // MARK: 重置定时器属性
    /// 重置定时器属性
    func resetTimerProperties() {
        // 注意运算符优先级：tolerance 以秒为单位，必须和 timeInterval/2 一起乘以 1000；负值会被调度器拒绝
        let intervalMs = max(0, Int(timeInterval * 1000))
        let leewayMs = max(0, Int((tolerance ?? (timeInterval / 2)) * 1000))
        stateLock.lock()
        timer?.schedule(deadline: .now(), repeating: (isRepeats ? .milliseconds(intervalMs) : .never), leeway: .milliseconds(leewayMs))
        stateLock.unlock()
    }
    
    // MARK: 定时器回调
    /// 定时器回调
    private func timerCall() {
        // 检查定时器是否已经失效。
        stateLock.lock()
        let invalidated = _isInvalidated
        let currentState = _state
        let callback = timerCallBack
        stateLock.unlock()
        if invalidated || currentState == .pause {
            return
        }
        if let callback = callback {
            callback(self)
        } else if let t = target, let s = selector {
            if let u = userInfo {
                DispatchQueue.main.async {
                    t.perform(s, with: u)
                }
            } else {
                DispatchQueue.main.async {
                    t.perform(s)
                }
            }
        }
    }
}

// MARK: - 一、初始化定时器方法(普通方式)
public extension JKWeakTimer {
    // MARK: 1.1、便利初始化器：初始化定时器
    /// 便利初始化器：初始化定时器
    /// - Parameters:
    ///   - ti: 定时器间隔 默认 1s
    ///   - aTarget: 调用者
    ///   - aSelector: 调用方法
    ///   - userInfo: 调用附加信息 默认 nil
    ///   - yesOrNo: 是否重复 默认  false
    convenience init(timeInterval ti: TimeInterval = 1.0, target aTarget: NSObjectProtocol, selector aSelector: Selector, userInfo: Any? = nil, repeats yesOrNo: Bool = false) {
        self.init()
        timeInterval = ti
        target = aTarget
        selector = aSelector
        self.userInfo = userInfo
        isRepeats = yesOrNo
        initTimer()
    }
    
    // MARK: 1.2、类方法初始化定时器 - 自动开启定时器
    /// 类方法初始化定时器 - 自动开启定时器
    /// - Parameters:
    ///   - ti: 定时器间隔 默认 1s
    ///   - aTarget: 调用者
    ///   - aSelector: 调用方法
    ///   - userInfo: 调用附加信息 默认 nil
    ///   - yesOrNo: 是否重复 默认 false
    /// - Returns: 已启动的timer
    static func scheduledTimer(timeInterval ti: TimeInterval = 1.0, target aTarget: NSObjectProtocol, selector aSelector: Selector, userInfo: Any? = nil, repeats yesOrNo: Bool = false) -> JKWeakTimer {
        let timer = JKWeakTimer()
        timer.timeInterval = ti
        timer.target = aTarget
        timer.selector = aSelector
        timer.userInfo = userInfo
        timer.isRepeats = yesOrNo
        timer.initTimer()
        timer.fire()
        return timer
    }
    
    // MARK: 1.3、便利初始化定时器（有队列）
    /// - Parameters:
    ///   - interval: 定时器间隔 默认 1s
    ///   - repeats: 是否重复 默认 false
    ///   - queue: 调用队列 默认 nil 全局队列
    ///   - block: 回调
    convenience init(timeInterval interval: TimeInterval = 1.0, repeats: Bool = false, queue: DispatchQueue? = nil, block: @escaping (JKWeakTimer) -> Void) {
        self.init()
        timeInterval = interval
        self.timerCallBack = block
        isRepeats = repeats
        initTimer(queue)
    }
    
    // MARK: 1.4、类方法初始化定时器（有队列）- 自动开启定时器
    /// 类方法初始化定时器（有队列）- 自动开启定时器
    /// - Parameters:
    ///   - interval: 定时器间隔 默认 1s
    ///   - repeats: 是否重复 默认 false
    ///   - queue: 调用队列 默认 nil 全局队列
    ///   - block: 回调
    /// - Returns: 已启动的timer
    static func scheduledTimer(timeInterval interval: TimeInterval = 1.0, repeats: Bool = false, queue: DispatchQueue? = nil, block: @escaping (JKWeakTimer) -> Void) -> JKWeakTimer {
        let timer = JKWeakTimer.init()
        timer.timeInterval = interval
        timer.timerCallBack = block
        timer.isRepeats = repeats
        timer.initTimer(queue)
        timer.fire()
        return timer
    }
}

// MARK: - 二、延迟执行的定时器
public extension JKWeakTimer {
    
    // MARK: 2.1、便利初始化定时器(可设置延迟执行日期)
    /// 便利初始化定时器(可设置延迟执行日期)
    /// - Parameters:
    ///   - date: 启动时间
    ///   - ti: 定时器间隔 默认 1S
    ///   - t: 调用者
    ///   - s: 调用方法
    ///   - ui: 调用其他信息 默认 nil
    ///   - rep: 是否重复 默认 false
    convenience init(fireAt date: Date, interval ti: TimeInterval = 1.0, target t: NSObjectProtocol, selector s: Selector, userInfo ui: Any? = nil, repeats rep: Bool = false) {
        self.init()
        _fireDate = date
        timeInterval = ti
        isRepeats = rep
        self.target = t
        self.selector = s
        self.userInfo = ui
        initTimer()
    }
    
    // MARK: 2.2、便利初始化定时器(有队列，可设置延迟执行日期)
    /// 便利初始化定时器(有队列，可设置延迟执行日期)
    /// - Parameters:
    ///   - date: 启动时间
    ///   - interval: 定时器间隔 默认 1s
    ///   - repeats: 是否重复 默认 false
    ///   - queue: 调用队列 默认 nil 全局队列
    ///   - block: 回调
    convenience init(fire date: Date, interval: TimeInterval = 1.0, repeats: Bool, queue: DispatchQueue? = nil, block: @escaping (JKWeakTimer) -> Void) {
        self.init()
        _fireDate = date
        timeInterval = interval
        isRepeats = repeats
        self.timerCallBack = block
        initTimer(queue)
    }
}
