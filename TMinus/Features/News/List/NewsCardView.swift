//
//  NewsCardView.swift
//  TMinus
//
//  Created by Sadegh on 09/07/2026.
//

import SwiftUI

// MARK: - NewsCardView

struct NewsCardView: View {
    let article: NewsArticle

    var body: some View {
        MediaCardView(imageURL: article.imageURL) {
            infoView
        }
    }

    private var infoView: some View {
        VStack(alignment: .leading, spacing: UIConstants.Spacing.small) {
            Text(article.title)
                .font(.headline)
                .lineLimit(UIConstants.Layout.titleLineLimit)

            Text(article.summary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(Constants.metadataLineLimit)

            metadataRow
        }
    }

    private var metadataRow: some View {
        // `ViewThatFits` stacks the labels when they don't fit side by side at large Dynamic Type.
        ViewThatFits(in: .horizontal) {
            metadataHStack
            metadataVStack
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    private var metadataHStack: some View {
        HStack(spacing: UIConstants.Spacing.small) {
            // The date keeps priority; the site name truncates first.
            newsSiteLabel
                .lineLimit(1)
                .truncationMode(.tail)
            dateLabel
                .lineLimit(1)
                .layoutPriority(1)
        }
    }

    private var metadataVStack: some View {
        VStack(alignment: .leading, spacing: UIConstants.Spacing.small / 2) {
            newsSiteLabel
                .lineLimit(1)
                .truncationMode(.tail)
            dateLabel
                .lineLimit(1)
        }
    }

    private var newsSiteLabel: some View {
        Label(article.newsSite, systemImage: Constants.Icon.newsSite)
    }

    private var dateLabel: some View {
        Label(article.publishedAt.formatted(Constants.publishedDateStyle), systemImage: UIConstants.Icon.calendar)
    }
}

// MARK: - Constants

private enum Constants {
    static let metadataLineLimit = 2

    enum Icon {
        static let newsSite = "newspaper"
    }

    static let publishedDateStyle = Date.FormatStyle()
        .month().day().year()
}

// MARK: - Previews

#Preview("Loaded") {
    NewsCardView(article: NewsPreviewFixtures.article)
        .padding()
}
