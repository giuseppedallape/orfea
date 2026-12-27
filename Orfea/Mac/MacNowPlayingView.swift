#if os(macOS) || os(iOS)
import SwiftUI
import PlexKit

/// Now Playing over the whole window, like Music's full-screen player: the cover large
/// over a slowly drifting blur of itself, the controls under it, and the lyrics (or
/// Up Next) beside it. Escape or its button closes it.
struct MacNowPlayingView: View {
    @Environment(PlayerModel.self) private var player
    @Environment(Library.self) private var library: Library?
    @Environment(MacWindowModel.self) private var window
    @Environment(AppSettings.self) private var settings

    @State private var palette: ArtworkPalette?
    @State private var quality: AudioQuality?
    /// The song's loudness, for the waveform seek bar.
    @State private var levels: [Float]?
    @State private var panel = MacSidePanel.Content.lyrics
    /// Too narrow for the panel beside the cover (an iPad mini upright): it takes the
    /// cover's place on request.
    @State private var showsNarrowPanel = false
    @State private var showsEqualizer = false

    var body: some View {
        ZStack {
            // The theme chosen in Personalization, as on the iPhone.
            PlayerBackdrop(
                style: settings.look.background,
                palette: palette,
                artworkPath: player.current?.artworkPath,
                isPlaying: player.isPlaying,
                visualizer: settings.look.visualizer
            )
            .ignoresSafeArea()

            if let track = player.current {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 64) {
                        playerColumn(track)
                            .frame(width: 440)
                            .frame(maxHeight: .infinity)
                        sidePanel
                            .frame(minWidth: 360, maxWidth: 560)
                    }
                    narrowColumn(track)
                        .frame(maxWidth: 520)
                        .frame(maxHeight: .infinity)
                }
                .padding(.horizontal, 56)
                .padding(.vertical, 32)
            } else {
                ContentUnavailableView("Not Playing", systemImage: "music.note")
            }
        }
        .overlay(alignment: .topTrailing) {
            HStack(spacing: 10) {
                if settings.showsEqualizerInPlayer { equalizerButton }
                closeButton
            }
            .padding(16)
        }
        #if os(iOS)
        // On the iPad, pulled down it goes, as a sheet would.
        .gesture(
            DragGesture(minimumDistance: 30)
                .onEnded { drag in
                    if drag.translation.height > 140, abs(drag.translation.width) < drag.translation.height {
                        window.showsNowPlaying = false
                    }
                }
        )
        #endif
        .fontDesign(settings.look.typeface.design)
        .environment(\.colorScheme, .dark)
        .loadsWaveform($levels)
        .task(id: player.current?.ratingKey) {
            guard let track = player.current else { return }
            palette = PaletteCache.shared.immediate(track.artworkPath)
            if palette == nil {
                palette = await PaletteCache.shared.palette(for: track.artworkPath, library: library)
            }
            // A song without lyrics opens on Up Next rather than on an empty page.
            if let library {
                let hasLyrics = await library.lyrics(for: track) != nil
                guard track.ratingKey == player.current?.ratingKey else { return }
                withAnimation(.smooth) { panel = hasLyrics ? .lyrics : .queue }
            }
            quality = if let library { await library.audioQuality(of: track) } else { track.audioQuality }
        }
        .onChange(of: player.current == nil) { _, isEmpty in
            if isEmpty { window.showsNowPlaying = false }
        }
    }

    private var closeButton: some View {
        Button { window.showsNowPlaying = false } label: {
            Image(systemName: "chevron.down")
                .font(.system(size: Self.closeSymbol, weight: .bold))
                .frame(width: Self.closeSide, height: Self.closeSide)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .keyboardShortcut(.cancelAction)
        .help(Text("Close Now Playing"))
        .accessibilityLabel(Text("Close Now Playing"))
    }

    private var equalizerButton: some View {
        Button { showsEqualizer.toggle() } label: {
            Image(systemName: "slider.vertical.3")
                .font(.system(size: Self.closeSymbol, weight: .bold))
                .foregroundStyle(settings.equalizer.isOn ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
                .frame(width: Self.closeSide, height: Self.closeSide)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .help(Text("Equalizer"))
        .accessibilityLabel(Text("Equalizer"))
        .accessibilityValue(settings.equalizer.isOn ? Text("On") : Text("Off"))
        .popover(isPresented: $showsEqualizer, arrowEdge: .bottom) { EqualizerPopover() }
    }

    #if os(macOS)
    private static let closeSide: CGFloat = 32
    private static let closeSymbol: CGFloat = 14
    #else
    private static let closeSide: CGFloat = 44
    private static let closeSymbol: CGFloat = 17
    #endif

    private func playerColumn(_ track: PlexMetadata) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            PlayerArtwork(
                path: track.artworkPath,
                style: settings.look.artwork,
                isPlaying: player.isPlaying,
                halo: settings.look.visualizer == .halo,
                haloColor: (palette?.backgroundColor ?? .white).mix(with: .white, by: 0.3)
            )
                .aspectRatio(1, contentMode: .fit)
                .shadow(color: .black.opacity(0.45), radius: 30, y: 18)
                .scaleEffect(player.isPlaying || settings.look.artwork == .vinyl ? 1 : 0.92)
                .animation(.spring(duration: 0.5, bounce: 0.3), value: player.isPlaying)
                .id(track.ratingKey)
                .transition(.opacity)
                // Narrower than the column in a low window: over the titles, wherever they are.
                .frame(maxWidth: .infinity, alignment: settings.look.titleAlignment == .center ? .center : .leading)
                .padding(.bottom, 28)

            titles(track)
                .padding(.bottom, 18)

            scrubber
            .padding(.bottom, 14)

            transport
                .padding(.bottom, 18)

            #if os(macOS)
            MacVolumeControl()
                .frame(maxWidth: .infinity)
            #else
            // The device's volume, as in the iPhone's player.
            VolumeSlider()
            #endif
        }
        .animation(.smooth, value: track.ratingKey)
    }

    private func titles(_ track: PlexMetadata) -> some View {
        let isCentered = settings.look.titleAlignment == .center
        return VStack(alignment: isCentered ? .center : .leading, spacing: 0) {
            Text(track.title)
                .font(.title2.bold())
                .lineLimit(2)
            Text([track.artistName, track.parentTitle].compactMap(\.self).joined(separator: " — "))
                .font(.title3)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .multilineTextAlignment(isCentered ? .center : .leading)
        .frame(maxWidth: .infinity, alignment: isCentered ? .center : .leading)
    }

    private var scrubber: some View {
        PlaybackScrubber(elapsed: player.elapsed, duration: player.duration, style: settings.look.seekBar, levels: levels) { [badge] in
            badge
        } onSeek: { player.seek(to: $0) }
    }

    private var badge: PlayingQualityBadge {
        PlayingQualityBadge(quality: quality, delivered: player.currentDeliveredQuality, isOptimized: player.currentTailoredRate != nil)
    }

    /// The cover and the controls, or the panel with the song small above it, and a
    /// button for each panel under the controls.
    @ViewBuilder
    private func narrowColumn(_ track: PlexMetadata) -> some View {
        VStack(spacing: 18) {
            if showsNarrowPanel {
                HStack(spacing: 14) {
                    ArtworkView(path: track.artworkPath, size: 160, cornerRadius: 8)
                        .frame(width: 64, height: 64)
                        .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(track.title).font(.headline).lineLimit(1)
                        Text(track.artistName ?? "").foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
                .onTapGesture { withAnimation(.smooth) { showsNarrowPanel = false } }
                .accessibilityAddTraits(.isButton)
                .accessibilityHint(Text("Shows the cover"))
                sidePanel(showsPicker: false)
                scrubber
                transport
            } else {
                playerColumn(track)
            }
            HStack(spacing: 14) {
                narrowPanelButton(.lyrics, title: "Lyrics", systemImage: "quote.bubble")
                narrowPanelButton(.queue, title: "Up Next", systemImage: "list.bullet")
            }
        }
    }

    private func narrowPanelButton(_ content: MacSidePanel.Content, title: LocalizedStringKey, systemImage: String) -> some View {
        let isOn = showsNarrowPanel && panel == content
        return Button {
            withAnimation(.smooth) {
                if isOn {
                    showsNarrowPanel = false
                } else {
                    panel = content
                    showsNarrowPanel = true
                }
            }
        } label: {
            Label(title, systemImage: systemImage)
                .font(.headline)
                .padding(.horizontal, 18)
                .frame(height: 44)
                .foregroundStyle(isOn ? AnyShapeStyle(.black) : AnyShapeStyle(.primary))
                .background(isOn ? AnyShapeStyle(.white) : AnyShapeStyle(.clear), in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .capsule)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private var transport: some View {
        HStack {
            Button { player.toggleShuffle() } label: {
                Image(systemName: "shuffle")
                    .foregroundStyle(player.isShuffled ? AnyShapeStyle(.primary) : AnyShapeStyle(.tertiary))
            }
            .accessibilityLabel(Text("Shuffle"))
            Spacer()
            Button { player.previous() } label: {
                skipSymbol("backward.fill")
            }
            .accessibilityLabel(Text("Previous"))
            Spacer()
            Button { player.togglePlayPause() } label: {
                playPauseLabel
            }
            .accessibilityLabel(player.isPlaying ? Text("Pause") : Text("Play"))
            Spacer()
            Button { player.next() } label: {
                skipSymbol("forward.fill")
            }
            .disabled(!player.hasNext)
            .accessibilityLabel(Text("Next"))
            Spacer()
            Button { player.cycleRepeatMode() } label: {
                Image(systemName: player.repeatMode == .one ? "repeat.1" : "repeat")
                    .foregroundStyle(player.repeatMode == .off ? AnyShapeStyle(.tertiary) : AnyShapeStyle(.primary))
            }
            .accessibilityLabel(Text("Repeat"))
        }
        .font(.system(size: 17, weight: .semibold))
        .buttonStyle(.plain)
        .padding(.horizontal, 4)
    }

    /// Previous and next in the chosen style.
    @ViewBuilder
    private func skipSymbol(_ name: String) -> some View {
        let symbol = Image(systemName: name)
        switch settings.look.controls {
        case .classic:
            symbol.font(.system(size: 26))
        case .glass:
            symbol
                .font(.system(size: 20))
                .frame(width: 52, height: 52)
                .contentShape(.circle)
                .glassEffect(.regular.interactive(), in: .circle)
        case .minimal:
            symbol.font(.system(size: 19, weight: .light))
        }
    }

    @ViewBuilder
    private var playPauseLabel: some View {
        switch settings.look.controls {
        case .classic:
            PlayPauseGlyph(size: 38)
        case .glass:
            PlayPauseGlyph(size: 30)
                .foregroundStyle((palette ?? .neutral).playerColor)
                .frame(width: 68, height: 68)
                .background(Circle().fill(.primary))
                .contentShape(.circle)
        case .minimal:
            PlayPauseGlyph(size: 28)
        }
    }

    private var sidePanel: some View { sidePanel(showsPicker: true) }

    /// Narrow, the buttons under the controls choose instead of the switch.
    private func sidePanel(showsPicker: Bool) -> some View {
        VStack(spacing: 18) {
            if showsPicker {
                Picker("", selection: $panel) {
                    Text("Lyrics").tag(MacSidePanel.Content.lyrics)
                    Text("Up Next").tag(MacSidePanel.Content.queue)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                #if os(iOS)
                .controlSize(.large)
                #endif
                .fixedSize()
            }

            switch panel {
            case .lyrics: LyricsPanel(accent: .white)
            case .queue: QueuePanel(isExpanded: .constant(false))
            }
        }
        .frame(maxHeight: .infinity)
    }
}

/// The cover, huge and blurred, turning slowly: the colours of the song filling the window.
struct MacArtworkBackdrop: View {
    let path: String?
    let palette: ArtworkPalette?

    @State private var turned = false

    var body: some View {
        GeometryReader { proxy in
            let side = max(proxy.size.width, proxy.size.height) * 1.5
            ZStack {
                (palette ?? .neutral).backgroundColor
                ArtworkView(path: path, size: 200, cornerRadius: 0, showsBorder: false)
                    .frame(width: side, height: side)
                    .rotationEffect(.degrees(turned ? 360 : 0))
                    .saturation(1.4)
                    .blur(radius: 90)
                    .opacity(0.9)
                ArtworkView(path: path, size: 200, cornerRadius: 0, showsBorder: false)
                    .frame(width: side * 0.7, height: side * 0.7)
                    .rotationEffect(.degrees(turned ? -360 : 0))
                    .offset(x: proxy.size.width * 0.2, y: proxy.size.height * 0.15)
                    .blur(radius: 70)
                    .blendMode(.plusLighter)
                    .opacity(0.35)
                Color.black.opacity((palette ?? .neutral).shade(0.32))
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
            .drawingGroup()
        }
        .overlay { AntiBandingGrain() }
        .onAppear {
            withAnimation(.linear(duration: 90).repeatForever(autoreverses: false)) { turned = true }
        }
        .accessibilityHidden(true)
    }
}
#endif
