//
//  Coordinator.swift
//  MusicStreamingBase
//
//  Created by Куат Оралбеков on 03.12.2025.
//

import XCoordinator
import UIKit

extension Coordinating {
    
    open class Navigation<Route: XCoordinator.Route, Localization>: XCoordinator.NavigationCoordinator<Route>, CoordinatorType {
        
        public var id: String = UUID().uuidString
        private var isReadyForTransitions = false
        private var deferredTransitions: [GenericAction<Action, Void>] = []
        private var capturedCoordinators: [String: ChildCoordinator] = [:]
        private var transitionsObserver: Action?
        private var state: HashState?
        
        private let localization: Localization
        public let container: Coordinating.Container
        public var tasks: SynchronizedArray<Task<Void, Error>> = SynchronizedArray()
        
        init(localization: Localization, parent: Container?, root: UINavigationController, initialRoute: Route? = nil) {
            self.localization = localization
            self.container = parent?.child(scope: .container) ?? Container()
            super.init(rootViewController: root, initialRoute: initialRoute)
        }
        
        public func updateHashState() {
            guard let state = state else { return }
            let stack = rootViewController.viewControllers
            
            switch state {
            case .parent(let last):
                if let idx = stack.firstIndex(where: { $0.hash == last }) {
                    if let next = stack[safe: idx + 1] {
                        self.state = .child(parent: last, initial: next.hash)
                    } else if let first = stack.first,
                              let second = stack[safe: 1] {
                        self.state = .child(parent: first.hash, initial: second.hash)
                    }
                } else if let first = stack.first,
                          let second = stack[safe: 1] {
                    self.state = .child(parent: first.hash, initial: second.hash)
                }
                
            case .child(let parent, let initial):
                let hasParent = stack.contains(where: { $0.hash == parent })
                let hasInitial = stack.contains(where: { $0.hash == initial })
                
                switch (hasParent, hasInitial) {
                case (true, true):
                    break
                case (true, false):
                    self.state = .parent(parent)
                default:
                    self.state = nil
                }
            }
        }
        
        public func perform(to route: Route, animated: Bool, completion: Action?) {
            guard isReadyForTransitions else {
                deferredTransitions.append(.init { [weak self] deferredCompletion in
                    guard let self else {
                        deferredCompletion.execute()
                        completion?.execute()
                        return
                    }
                    self.perform(to: route, animated: animated, completion: Action {
                        deferredCompletion.execute()
                        completion?.execute()
                    })
                })
                return
            }
            
            updateHashState()
            
            trigger(route, with: .init(animated: animated)) { [weak self] in
                guard let self else {
                    completion?.execute()
                    return
                }
                self.updateHashState()
                self.notifyChildrenAboutCurrentStack()
                completion?.execute()
            }
        }
        
        private func notifyChildrenAboutCurrentStack() {
            capturedCoordinators = capturedCoordinators.filter { $0.value.stillInStack }
        }
        
        deinit {
            tasks.drain()
        }
    }
}

extension Coordinating.Navigation: Coordinating.ChildCoordinator {
    
    public var stillInStack: Bool {
        guard let state else { return true }
        let stack = rootViewController.viewControllers
        
        switch state {
        case let .parent(hash):
            return stack.contains(where: { $0.hash == hash })
        case let .child(parent, initial):
            return stack.count(where: { $0.hash == parent || $0.hash == initial }) == 2
        }
    }
    
    public func setupHashState() {
        guard let hash = rootViewController.viewControllers.last?.hash else {
            isReadyForTransitions = true
            return
        }
        state = .parent(hash)
    }
    
    public func observeTransitions(_ result: Action) {
        transitionsObserver = result
        isReadyForTransitions = true
    }
    
    public func performInitialRoutesIfNeeded(_ result: Action) {
        guard !deferredTransitions.isEmpty else {
            result.execute()
            return
        }
        
        tasks.append(Task { [weak self] in
            guard let self else {
                result.execute()
                return
            }
            
            try await withThrowingTaskGroup(of: Void.self, returning: Void.self) { [weak self] group in
                guard let self else { return }
                for transition in deferredTransitions {
                    group.addTask {
                        await withCheckedContinuation { continuation in
                            transition.execute(input: .init {
                                continuation.resume(with: .success(()))
                            })
                        }
                    }
                }
                try await group.waitForAll()
            }
            
            await MainActor.run { [weak self] in
                self?.deferredTransitions.removeAll()
                result.execute()
            }
        })
    }
}
