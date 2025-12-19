//
//  Tabs.Builder.swift
//  MusicStreamingBase
//
//  Created by Куат Оралбеков on 17.12.2025.
//

extension Tabs {
    
    struct Builder: BuilderType {
        typealias Localization = Tabs.Localization
        typealias Segue = Tabs.Segue
        typealias Context = Tabs.Context
        typealias Product = Tabs.Coordinator
        
        let container: Coordinating.Container
        
        init(parent: Coordinating.Container) {
            self.container = parent.child(scope: .container)
        }
        
        func register(localization: Tabs.Localization, routing: @escaping (Tabs.Segue) -> Void) {
            container.register(Tabs.Coordinator.self) { _ in
                return Tabs.Coordinator(parent: self.container)
            }
        }
        
        func make(context: Tabs.Context) -> Tabs.Coordinator {
            guard let coord = container.resolve(Tabs.Coordinator.self) else {
                return Tabs.Coordinator(parent: container) // fallback с parent
            }
            return coord
        }
        
    }
    
}
