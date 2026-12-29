import SwiftUI

/// The Movement: a browsable record of communities pushing Flock out, plus a
/// short action callout. Presented from the celebration and from Profile.
struct MovementView: View {
    @State private var query = ""
    @State private var filter: ResistanceStatus? = nil
    @State private var showShare = false

    private var filtered: [ResistanceEntry] {
        MovementData.entries.filter { entry in
            let matchesFilter = filter == nil || entry.status == filter
            let matchesQuery = query.isEmpty || entry.searchKey.contains(query.lowercased())
            return matchesFilter && matchesQuery
        }
    }

    var body: some View {
        ZStack {
            Color.flockBG.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    heroCard
                    actionCard
                    searchField
                    filterChips

                    if filtered.isEmpty {
                        emptyState
                    } else {
                        VStack(spacing: 10) {
                            ForEach(filtered) { entry in
                                EntryRow(entry: entry)
                            }
                        }
                    }

                    Text("A sample of real, individually reported decisions. The nationwide total is larger and still climbing. Dates and details come from public reporting and community trackers.")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.flockTextSub.opacity(0.6))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                        .padding(.top, 4)
                        .padding(.bottom, 100)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
        }
        .navigationTitle("The Movement")
        .navigationBarTitleDisplayMode(.large)
        .preferredColorScheme(.dark)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showShare = true } label: {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundStyle(Color.flockSafe)
                }
            }
        }
        .sheet(isPresented: $showShare) {
            ShareSheet(items: [MovementData.shareText])
        }
    }

    // MARK: - Hero

    private var heroCard: some View {
        GlassCard(cornerRadius: 20) {
            VStack(spacing: 6) {
                Text("COMMUNITIES FIGHTING BACK")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.flockSafe)
                    .tracking(1.8)
                    .padding(.top, 18)

                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Text("\(MovementData.communitiesCount)")
                        .font(.system(size: 58, weight: .black, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color.flockSafe, Color(hex: "22D3EE")],
                                startPoint: .leading, endPoint: .trailing
                            )
                        )
                    Text("+")
                        .font(.system(size: 40, weight: .black, design: .rounded))
                        .foregroundStyle(Color.flockSafe)
                }

                Text("have ended, shut off, or rejected Flock")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.flockText)
                    .padding(.bottom, 18)
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Action callout

    private var actionCard: some View {
        GlassCard(cornerRadius: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Image(systemName: "megaphone.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.flockCaution)
                    Text("Want your town on this list?")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.flockText)
                }
                stepRow("1", "Open the map and screenshot the cameras near you.")
                stepRow("2", "Ask your council, in writing: who can search them, how long is data kept, and have federal agencies queried them?")
                stepRow("3", "Bring these examples. A council that sees a wave reconsiders.")

                Button { showShare = true } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "square.and.arrow.up")
                        Text("Share the movement")
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.flockBG)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(Color.flockCaution)
                    .clipShape(RoundedRectangle(cornerRadius: 11))
                }
                .padding(.top, 2)
            }
            .padding(16)
        }
    }

    private func stepRow(_ num: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(num)
                .font(.system(size: 11, weight: .black, design: .monospaced))
                .foregroundStyle(Color.flockCaution)
                .frame(width: 18, height: 18)
                .background(Color.flockCaution.opacity(0.15))
                .clipShape(Circle())
            Text(text)
                .font(.system(size: 12.5))
                .foregroundStyle(Color.flockTextSub)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    // MARK: - Search + filters

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.flockTextSub)
            TextField("Is your city on the list?", text: $query)
                .font(.system(size: 15))
                .foregroundStyle(Color.flockText)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.words)
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.flockTextSub)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.flockSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(nil, "All")
                ForEach(ResistanceStatus.allCases, id: \.self) { s in
                    chip(s, s.rawValue)
                }
            }
        }
    }

    private func chip(_ status: ResistanceStatus?, _ label: String) -> some View {
        let selected = filter == status
        let tint = status?.color ?? Color.flockPrimary
        return Button {
            withAnimation(.easeOut(duration: 0.15)) { filter = status }
            HapticManager.impact(.light)
        } label: {
            HStack(spacing: 5) {
                if let status { Image(systemName: status.icon).font(.system(size: 10, weight: .bold)) }
                Text(label)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(selected ? Color.flockBG : tint)
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
            .background(selected ? tint : tint.opacity(0.12))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 28))
                .foregroundStyle(Color.flockTextSub.opacity(0.5))
            Text("Not in our sample yet")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.flockText)
            Text("The full nationwide count is far larger than this list. If your town acted, you could be the one who gets it added. Report it and tell your neighbors.")
                .font(.system(size: 12))
                .foregroundStyle(Color.flockTextSub)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
        }
        .padding(.vertical, 30)
    }
}

// MARK: - Entry Row

private struct EntryRow: View {
    let entry: ResistanceEntry

    var body: some View {
        GlassCard(cornerRadius: 14) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(entry.status.color.opacity(0.15))
                        .frame(width: 44, height: 44)
                    Image(systemName: entry.status.icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(entry.status.color)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("\(entry.place), \(entry.state)")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.flockText)
                        Text(entry.when)
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(Color.flockTextSub)
                    }
                    Text(entry.note)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.flockTextSub)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
        .overlay(alignment: .topTrailing) {
            Text(entry.status.rawValue.uppercased())
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .foregroundStyle(entry.status.color)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(entry.status.color.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 5))
                .padding(10)
        }
    }
}
