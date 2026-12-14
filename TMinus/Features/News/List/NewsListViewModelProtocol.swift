//
//  NewsListViewModelProtocol.swift
//  TMinus
//
//  Created by Sadegh on 09/07/2026.
//

import Foundation

@MainActor
protocol NewsListViewModelProtocol: ViewModelProtocol
where State == NewsListState, Trigger == NewsListTrigger {}

extension PagedListViewModel: NewsListViewModelProtocol
where Feature == NewsListFeature {}

extension StaticViewModel: NewsListViewModelProtocol
where State == NewsListState, Trigger == NewsListTrigger {}
