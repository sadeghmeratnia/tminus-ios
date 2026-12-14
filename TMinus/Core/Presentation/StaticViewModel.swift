//
//  StaticViewModel.swift
//  TMinus
//
//  Created by Sadegh on 28/05/2026.
//

import Observation

@MainActor
@Observable
final class StaticViewModel<State, Trigger>: ViewModelProtocol {
    private(set) var state: State
    init(state: State) {
        self.state = state
    }

    func onTrigger(_: Trigger) {}
}
