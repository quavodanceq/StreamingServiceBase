//
//  Transition.swift
//  MusicStreamingBase
//
//  Created by Куат Оралбеков on 01.12.2025.
//

import XCoordinator
import UIKit

extension Transition where RootViewController == UIViewController {
    
    static func present(_ presentable: Presentable, animation: Animation? = nil, completion: Action? = nil) -> Transition {
        Transition(presentables: [presentable], animationInUse: nil) { root, options, completionHandler in
            root.present(presentable.viewController,
                         animated: options.animated) {
                completion?.execute()
                completionHandler?()
            }
        }
    }
    
    static func dismiss(animation: Animation? = nil, completion: Action? = nil) -> Transition {
        Transition(presentables: [], animationInUse: nil) { root, options, completionHandler in
            root.dismiss(animated: options.animated) {
                completion?.execute()
                completionHandler?()
            }
        }
    }
    
    
    static func embedReplacing(_ presentable: Presentable, transitionOptions: EmbedTransitionOptions? = .default, animation: Animation? = nil, completion: Action? = nil) -> Transition {
        Transition(presentables: [presentable], animationInUse: nil) { root, options, completion in
            root.embedReplacing(
                to: presentable.viewController,
                in: root,
                options: transitionOptions
            ) {
                presentable.presented(from: root)
                completion?()
            }
        }
    }
    
    static func none(completion: Action? = nil) -> Transition {
        Transition(presentables: [], animationInUse: nil) { _, _, completionHandler in
            completion?.execute()
            completionHandler?()
        }
    }
}

private extension UIViewController {
    
    func embedReplacing(
        to viewController: UIViewController,
        in container: Container,
        options: EmbedTransitionOptions?,
        completion: PresentationHandler?
    ) {
        let current = container.viewController.children.first
        guard current !== viewController else {
            completion?()
            return
        }
        if let current = current, let options = options {
            addChild(viewController)
            transition(
                from: current,
                to: viewController,
                duration: options.duration,
                options: options.animationOptions,
                animations: { },
                completion: { _ in
                    current.view.removeFromSuperview()
                    current.removeFromParent()
                    current.didMove(toParent: nil)
                    
                    viewController.didMove(toParent: self)
                    completion?()
                }
            )
            return
        }
        removeAllChildren(from: container)
        viewController.willMove(toParent: self)
        viewController.view.translatesAutoresizingMaskIntoConstraints = false
        addChild(viewController)
        view.addSubview(viewController.view)
        NSLayoutConstraint.activate([
            view.leadingAnchor.constraint(equalTo: viewController.view.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: viewController.view.trailingAnchor),
            view.topAnchor.constraint(equalTo: viewController.view.topAnchor),
            view.bottomAnchor.constraint(equalTo: viewController.view.bottomAnchor)
        ])
        viewController.didMove(toParent: self)
        completion?()
    }
    
    func removeAllChildren(from container: Container) {
        container.viewController.children.forEach {
            $0.view.removeFromSuperview()
            $0.removeFromParent()
            $0.didMove(toParent: nil)
        }
    }
}

public struct EmbedTransitionOptions {
    public let duration: TimeInterval
    public let animationOptions: UIView.AnimationOptions
    
    public init(duration: TimeInterval, animationOptions: UIView.AnimationOptions) {
        self.duration = duration
        self.animationOptions = animationOptions
    }
    
    public static var `default`: Self {
        .init(duration: 0.25, animationOptions: .transitionCrossDissolve)
    }
}

public extension Transition {
    
    static func multiple(
        _ transitions: [Transition],
        completion: Action? = nil
    ) -> Transition {
        Transition(presentables: [], animationInUse: nil) { root, options, completionHandler in
            guard !transitions.isEmpty else {
                completion?.execute()
                completionHandler?()
                return
            }
            
            func performNext(at index: Int) {
                guard index < transitions.count else {
                    completion?.execute()
                    completionHandler?()
                    return
                }
                
                let transition = transitions[index]
                transition.perform(
                    on: root,
                    with: options,
                    completion: {
                        performNext(at: index + 1)
                    }
                )
            }
            performNext(at: 0)
        }
    }
}
