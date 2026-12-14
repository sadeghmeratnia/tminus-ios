//
//  ViewModelProtocol.swift
//  TMinus
//
//  Created by Sadegh on 07/05/2026.
//

import Observation

@MainActor
protocol ViewModelProtocol: AnyObject, Observable {
    associatedtype State
    associatedtype Trigger

    var state: State { get }
    func onTrigger(_ trigger: Trigger)

    /// Cancels in-flight work; views call it from `.onDisappear`. Defaults to a no-op.
    func cancelInFlightWork()

    /// Triggers a refresh and awaits its load so `.refreshable` keeps its spinner. Defaults to a no-op.
    func refresh() async
}

extension ViewModelProtocol {
    func cancelInFlightWork() {}
    func refresh() async {}
}
