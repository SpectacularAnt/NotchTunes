import Foundation

// Tests for SystemNowPlaying.sameSong, which song wins, and which apps show. Run with Tools/test-nowplaying.sh.

var failures = 0
func check(_ name: String, _ ok: Bool) {
    print((ok ? "pass  " : "FAIL  ") + name)
    if !ok { failures += 1 }
}

let m = SystemNowPlaying.sameSong
check("the same title matches", m("The Night We Met", "The Night We Met"))
check("case doesn't matter", m("the night we met", "The Night We Met"))
check("one with a featured artist added matches",
      m("The Night We Met (feat. Justin Beaulieu)", "The Night We Met"))
check("either way round", m("The Night We Met", "The Night We Met (feat. Justin Beaulieu)"))
check("a live version's suffix matches", m("Stylo - Live", "Stylo"))
check("a different song doesn't", !m("The Night We Met", "Night Changes"))
check("a longer word sharing the start doesn't", !m("Stay", "Stayin' Alive"))
check("very short titles must match exactly", !m("Go", "Go Your Own Way"))
check("an empty title never matches", !m("", "The Night We Met"))

// Which song wins. Music and Spotify come straight from the apps; anything
// else comes through Now Playing and should never push them aside.
func song(_ source: String, playing: Bool, system: Bool = false) -> Track {
    Track(title: "\(source) song", artist: "", album: "", isPlaying: playing, source: source,
          position: 0, duration: 100, volume: 50, trackID: source, artwork: nil, viaSystem: system)
}
let pick = NowPlayingReader.choose
check("Music playing beats YouTube playing",
      pick([song("Music", playing: true)], song("Google Chrome", playing: true, system: true), nil)?.source == "Music")
check("Spotify playing beats Books playing",
      pick([song("Spotify", playing: true)], song("Books", playing: true, system: true), "Books")?.source == "Spotify")
check("YouTube playing beats Music paused",
      pick([song("Music", playing: false)], song("Google Chrome", playing: true, system: true), "Music")?.source == "Google Chrome")
check("all paused: the one that played last",
      pick([song("Music", playing: false)], song("Google Chrome", playing: false, system: true), "Google Chrome")?.source == "Google Chrome")
check("all paused, nothing known to have played: Music first",
      pick([song("Music", playing: false)], song("Google Chrome", playing: false, system: true), nil)?.source == "Music")
check("nothing at all is nothing", pick([], nil, "Music") == nil)

// Which Now Playing apps are shown at all.
let named = { (id: String, any: Bool) in SystemNowPlaying.name(for: id, anyApp: any, localizedName: { _ in "Google Chrome" }) }
check("Podcasts is always shown", named("com.apple.podcasts", false) == "Podcasts")
check("Books is always shown", named("com.apple.iBooksX", false) == "Books")
check("a browser only with the setting on", named("com.google.Chrome", false) == nil)
check("a browser by its own name with it on", named("com.google.Chrome", true) == "Google Chrome")
check("Music never comes through here", named("com.apple.Music", true) == nil)
check("Spotify never comes through here", named("com.spotify.client", true) == nil)
check("an unknown app is nothing", named("", true) == nil)

// How the buttons skip.
check("Books skips 15 seconds each way",
      song("Books", playing: true).skipsByTime.map { $0.back == 15 && $0.forward == 15 } == true)
check("Podcasts skips 15 back and 30 on",
      song("Podcasts", playing: true).skipsByTime.map { $0.back == 15 && $0.forward == 30 } == true)
check("a browser uses previous and next", song("Safari", playing: true).skipsByTime == nil)

print(failures == 0 ? "\nall passed" : "\n\(failures) failed")
exit(failures == 0 ? 0 : 1)
