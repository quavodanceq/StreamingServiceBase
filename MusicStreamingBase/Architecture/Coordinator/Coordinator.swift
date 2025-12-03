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
        
        deinit {
            tasks.drain()
        }
        
    }
    
}

extension Coordinating.Navigation: Coordinating.ChildCoordinator {
    
    /// Базовый навигационный координатор хранит child-координаторов, контролирует их вставку в стек UINavigationController и гарантирует, что переходы запускаются только после того, как дочерний координатор реально встроен в иерархию. Для этого используются HashState,
    /// очередь отложенных переходов, наблюдатель transitionsObserver и вспомогательные методы setChild / performInitialRoutesIfNeeded.
    ///
    /**
     ChildCoordinator описывает минимум, который должен уметь любой дочерний координатор,
     чтобы родитель мог безопасно управлять его жизненным циклом (удерживать ссылку, наблюдать за стеком, запускать отложенные переходы).
     */
    
    /// true, пока контроллеры ребёнка присутствуют в стекe; false означает, что можно освобождать координатор.
    public var stillInStack: Bool {
        guard let state else { return true }
        switch state {
        case let .parent(hash):
            return rootViewController.children.contains(where: { $0.hash == hash })
        case let .child(parent, initial):
            return rootViewController.children.count(where: { $0.hash == parent || $0.hash == initial }) == 2
        }
    }
    
    /**
     HashState – «слепок» собственного стека дочернего координатора.
     Сохраняем хэши UIViewController’ов в момент установки, чтобы позже быстро понять, остался ли координатор в иерархии.
     */
    
    /// Фиксирует начальное состояние стека (хэши UIViewController’ов), чтобы stillInStack работал корректно.
    public func setupHashState() {
        guard let hash = rootViewController.children.last?.hash else {
            isReadyForTransitions = true
            return
        }
        state = .parent(hash)
    }
    
    /// Родитель сообщает: «ты встроен в навигацию, можешь триггерить переходы». Передаёт action для обратной связи.
    public func observeTransitions(_ result: Action) {
        transitionsObserver = result
        isReadyForTransitions = true
    }
    
    /// Выполняет все perform, которые были запрошены до момента observeTransitions, и только затем уведомляет родителя.
    public func performInitialRoutesIfNeeded(_ result: Action) {
        guard !deferredTransitions.isEmpty else {
            result.execute()
            return
        }
        
        tasks.append(Task { [weak self] in
            guard let self else { return }
            try await withThrowingTaskGroup(of: Void.self, returning: Void.self) { [weak self] group in
                guard let self else { return }
                for transition in deferredTransitions {
                    group.addTask {
                        await withCheckedContinuation { continuation in
                            transition.execute(input: .init(closure: { 
                                continuation.resume(with: .success(()))
                            }))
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
