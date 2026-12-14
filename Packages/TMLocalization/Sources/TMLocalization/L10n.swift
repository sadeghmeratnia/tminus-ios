//
//  L10n.swift
//  TMinus
//
//  Created by Sadegh on 07/05/2026.
//

import Foundation

/// Accessors resolve through the generated `LocalizedStringResource` symbols, so a removed catalog key fails the build.
public enum L10n {
    public enum Common {
        public static var unknown: String {
            String(localized: .commonUnknown)
        }

        public static var loadingMore: String {
            String(localized: .commonLoadingMore)
        }
    }

    public enum AppLaunch {
        public static var title: String {
            String(localized: .appLaunchTitle)
        }

        public static var description: String {
            String(localized: .appLaunchDescription)
        }

        public static var retryAction: String {
            String(localized: .appLaunchRetryAction)
        }
    }

    public enum Error {
        public enum Network {
            public static var unauthorized: String {
                String(localized: .errorNetworkUnauthorized)
            }

            public static var rateLimited: String {
                String(localized: .errorNetworkRateLimited)
            }

            public static var serverUnavailable: String {
                String(localized: .errorNetworkServerUnavailable)
            }

            public static var transport: String {
                String(localized: .errorNetworkTransport)
            }

            public static var timeout: String {
                String(localized: .errorNetworkTimeout)
            }

            public static var decoding: String {
                String(localized: .errorNetworkDecoding)
            }

            public static var clientError: String {
                String(localized: .errorNetworkClientError)
            }

            public static var unknown: String {
                String(localized: .errorNetworkUnknown)
            }
        }
    }

    public enum Launches {
        public static var navigationTitle: String {
            String(localized: .launchesNavigationTitle)
        }

        public static var loading: String {
            String(localized: .launchesLoading)
        }

        public static var errorTitle: String {
            String(localized: .launchesErrorTitle)
        }

        public static var emptyTitle: String {
            String(localized: .launchesEmptyTitle)
        }

        public static var emptyDescription: String {
            String(localized: .launchesEmptyDescription)
        }

        public static var noResultsTitle: String {
            String(localized: .launchesNoResultsTitle)
        }

        public static var noResultsDescription: String {
            String(localized: .launchesNoResultsDescription)
        }

        public static var modePicker: String {
            String(localized: .launchesModePicker)
        }

        public static var retryAction: String {
            String(localized: .launchesRetryAction)
        }

        public static var searchPrompt: String {
            String(localized: .launchesSearchPrompt)
        }

        public enum Mode {
            public static var upcoming: String {
                String(localized: .launchesModeUpcoming)
            }

            public static var previous: String {
                String(localized: .launchesModePrevious)
            }
        }

        public enum Status {
            public static var go: String {
                String(localized: .launchesStatusGo)
            }

            public static var tbd: String {
                String(localized: .launchesStatusTbd)
            }

            public static var hold: String {
                String(localized: .launchesStatusHold)
            }

            public static var success: String {
                String(localized: .launchesStatusSuccess)
            }

            public static var failure: String {
                String(localized: .launchesStatusFailure)
            }

            public static var unknown: String {
                String(localized: .launchesStatusUnknown)
            }

            /// Prefix for `StatusPill`'s accessibility label, since the bare status word is ambiguous to VoiceOver.
            public static var accessibilityLabelPrefix: String {
                String(localized: .launchesStatusAccessibilityLabelPrefix)
            }
        }

        public enum Detail {
            public static var rocket: String {
                String(localized: .launchesDetailRocket)
            }

            public static var launchPad: String {
                String(localized: .launchesDetailLaunchPad)
            }

            public static var location: String {
                String(localized: .launchesDetailLocation)
            }

            public static var windowStart: String {
                String(localized: .launchesDetailWindowStart)
            }

            public static var windowEnd: String {
                String(localized: .launchesDetailWindowEnd)
            }

            public static var mission: String {
                String(localized: .launchesDetailMission)
            }

            public static var missionType: String {
                String(localized: .launchesDetailMissionType)
            }

            public static var missionDescription: String {
                String(localized: .launchesDetailMissionDescription)
            }

            public static var orbit: String {
                String(localized: .launchesDetailOrbit)
            }

            public static var watchWebcast: String {
                String(localized: .launchesDetailWatchWebcast)
            }

            public static var relatedNewsTitle: String {
                String(localized: .launchesDetailRelatedNewsTitle)
            }
        }
    }

    public enum News {
        public static var navigationTitle: String {
            String(localized: .newsNavigationTitle)
        }

        public static var loading: String {
            String(localized: .newsLoading)
        }

        public static var errorTitle: String {
            String(localized: .newsErrorTitle)
        }

        public static var emptyTitle: String {
            String(localized: .newsEmptyTitle)
        }

        public static var emptyDescription: String {
            String(localized: .newsEmptyDescription)
        }

        public static var noResultsTitle: String {
            String(localized: .newsNoResultsTitle)
        }

        public static var noResultsDescription: String {
            String(localized: .newsNoResultsDescription)
        }

        public static var retryAction: String {
            String(localized: .newsRetryAction)
        }

        public static var searchPrompt: String {
            String(localized: .newsSearchPrompt)
        }

        public enum Detail {
            public static var readFullArticle: String {
                String(localized: .newsDetailReadFullArticle)
            }
        }
    }

    public enum Tabs {
        public static var launches: String {
            String(localized: .tabsLaunches)
        }

        public static var news: String {
            String(localized: .tabsNews)
        }
    }
}
