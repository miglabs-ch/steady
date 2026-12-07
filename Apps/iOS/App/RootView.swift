import SteadyCore
import SteadyDesign
import SwiftUI

/// Onboarding on first launch; then `TabView` on compact width, `NavigationSplitView` on regular width.
struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var model = model
        Group {
            if !model.settings.onboardingDone {
                OnboardingView()
            } else if sizeClass == .regular {
                SplitRootView()
            } else {
                TabRootView()
            }
        }
        .tint(SteadyColor.accent)
        .preferredColorScheme(model.settings.theme.colorScheme)
        .sheet(isPresented: $model.isCheckInPresented) {
            CheckInSheet(existing: model.todayCheckIn)
        }
        .sheet(isPresented: $model.isScoreInfoPresented) {
            ScoreInfoSheet()
        }
        .task { await model.refresh() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await model.refresh() }
            }
        }
    }
}

/// iPhone, and iPad in Slide Over or narrow Split View.
struct TabRootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        TabView(selection: $model.section) {
            NavigationStack { TodayView() }
                .tabItem { Label("Aujourd’hui", systemImage: "sun.max") }
                .tag(AppSection.today)
            NavigationStack { TrendsView() }
                .tabItem { Label("Tendances", systemImage: "chart.xyaxis.line") }
                .tag(AppSection.trends)
            NavigationStack { SettingsView() }
                .tabItem { Label("Réglages", systemImage: "gearshape") }
                .tag(AppSection.settings)
        }
    }
}

/// iPad, regular width: sidebar + detail. With a wide detail, Today and Trends sit side by side.
struct SplitRootView: View {
    @Environment(AppModel.self) private var model
    @State private var columnVisibility: NavigationSplitViewVisibility = .doubleColumn

    private var selection: Binding<AppSection?> {
        Binding(get: { model.section }, set: { if let section = $0 { model.section = section } })
    }

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            List(selection: selection) {
                Wordmark()
                    .listRowBackground(Color.clear)
                    .padding(.vertical, Spacing.xs)
                ForEach(AppSection.allCases) { section in
                    NavigationLink(value: section) {
                        Label(section.title, systemImage: section.symbol)
                    }
                    .hoverEffect(.highlight)
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 280, ideal: 300, max: 320)
            .safeAreaInset(edge: .bottom) {
                Text("Steady n’est pas un dispositif médical.")
                    .font(.footnote)
                    .foregroundStyle(SteadyColor.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Spacing.m)
            }
        } detail: {
            NavigationStack {
                detail
            }
        }
        .onAppear {
            if model.isSidebarCollapsed {
                columnVisibility = .detailOnly
            }
        }
    }

    @ViewBuilder
    private var detail: some View {
        switch model.section {
        case .today:
            GeometryReader { proxy in
                if proxy.size.width >= 760 {
                    HStack(alignment: .top, spacing: Spacing.l) {
                        TodayContent(ringMetrics: .pad)
                            .frame(maxWidth: 520)
                        ScrollView {
                            TrendsContent()
                                .padding(.vertical, Spacing.m)
                        }
                        .frame(maxWidth: 520)
                    }
                    .padding(.horizontal, Spacing.xl)
                    .frame(maxWidth: .infinity)
                } else {
                    TodayContent(ringMetrics: .pad)
                        .padding(.horizontal, Spacing.xs)
                }
            }
            .background(SteadyColor.bg.ignoresSafeArea())
            .navigationTitle("Aujourd’hui")
            .toolbar { padToolbar }
        case .trends:
            TrendsView()
                .toolbar { padToolbar }
        case .settings:
            SettingsView()
        }
    }

    @ToolbarContentBuilder
    private var padToolbar: some ToolbarContent {
        if model.isDemo {
            ToolbarItem(placement: .secondaryAction) { DemoChip() }
        }
        ToolbarItem(placement: .primaryAction) {
            Button {
                model.isCheckInPresented = true
            } label: {
                Label("Check-in", systemImage: "square.and.pencil")
                    .labelStyle(.titleAndIcon)
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(SteadyColor.onAccent)
        }
    }
}

extension AppSection {
    var title: LocalizedStringKey {
        switch self {
        case .today: "Aujourd’hui"
        case .trends: "Tendances"
        case .settings: "Réglages"
        }
    }

    var symbol: String {
        switch self {
        case .today: "sun.max"
        case .trends: "chart.xyaxis.line"
        case .settings: "gearshape"
        }
    }
}

/// Keyboard shortcuts, listed in the ⌘ menu on iPad.
struct SteadyCommands: Commands {
    let model: AppModel

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("Nouveau check-in") { model.isCheckInPresented = true }
                .keyboardShortcut("n", modifiers: .command)
                .disabled(!model.settings.onboardingDone)
        }
        CommandGroup(before: .sidebar) {
            Button("Aujourd’hui") { model.section = .today }
                .keyboardShortcut("1", modifiers: .command)
            Button("Tendances") { model.section = .trends }
                .keyboardShortcut("2", modifiers: .command)
            Button("Réglages") { model.section = .settings }
                .keyboardShortcut(",", modifiers: .command)
            Button("Actualiser") { Task { await model.refresh() } }
                .keyboardShortcut("r", modifiers: .command)
            Button("Période précédente") { model.trendsPeriod = .week }
                .keyboardShortcut("[", modifiers: .command)
            Button("Période suivante") { model.trendsPeriod = .month }
                .keyboardShortcut("]", modifiers: .command)
        }
    }
}
