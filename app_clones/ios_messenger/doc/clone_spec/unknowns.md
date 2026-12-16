# Unknowns & Implementation Guidance — Apple Messages (iOS 26)

Details that public Apple iOS 26 documentation and Simulator captures could not confirm with 100% precision, paired with pragmatic guidance for the Flutter / `SuperEditor` implementation:

1. **Exact Liquid Glass Metal Shader Refraction Parameters:**
   - *Unknown:* Apple's private `UIGlassEffect` shader performs real-time chromatic dispersion and specular edge refraction in Metal that Flutter's `BackdropFilter` cannot replicate identically without custom fragment shaders.
   - *Guidance:* Approximate iOS 26 Liquid Glass faithfully using `BackdropFilter(filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20))`, subtle translucent tinted fill (`#FDFDFD` at ~84% light / `#1A1A1C` at ~78% dark), a crisp `0.6 px` inner/outer specular border gradient, and soft diffused elevation shadow matching `S01`–`S04` and `S11`.
2. **Exact Keyframe Timing & Physics Curves for the 8 Text Effects (`Big`, `Small`, `Shake`, `Nod`, `Explode`, `Ripple`, `Bloom`, `Jitter`):**
   - *Unknown:* Apple does not publish exact millisecond timings, damping ratios, or per-glyph stagger delays for iOS 18/26 Text Effects.
   - *Guidance:* Implement crisp, tasteful per-character / per-span Flutter animations (`AnimationController` driven) matching the visual character of each effect visible in `S04`:
     - `Big`: gentle scale pulse (`1.0 → 1.32 → 1.0`) with heavier weight feel
     - `Small`: subtle shrink pulse (`1.0 → 0.72 → 1.0`)
     - `Shake`: horizontal damped oscillation (`±3.5 px`)
     - `Nod`: vertical nodding oscillation (`±3.5 px`)
     - `Explode`: radial outward glyph scatter + slight rotation burst then spring back (as visible on `"Explode"` in `S04`)
     - `Ripple`: traveling sine wave vertical offset + scale across individual glyphs left-to-right
     - `Bloom`: progressive glyph scale-up bloom from left to right
     - `Jitter`: rapid micro random-seed horizontal/vertical tremor per glyph
3. **Proprietary SF Pro Font Licensing:**
   - *Unknown / Licensing:* Apple's `SF Pro Text` / `SF Pro Display` cannot be redistributed in an open-source repo.
   - *Guidance:* Use platform default Cupertino typography (`fontFamily: '.SF Pro Text'` / Flutter default iOS font on Apple platforms, gracefully falling back to clean sans-serif / Roboto in headless tests and non-Apple platforms).
4. **Live iMessage Simulator States Without Apple Account:**
   - *Unknown:* Xcode's iOS 26.5 Simulator (`23F77`) does not allow signing into production iMessage without an Apple Account, so blue-bubble live captures came from Apple's official iOS 26 Support CDN (`S01`, `S04`–`S14`) while live Light/Dark composer & keyboard geometry came directly from the iOS 26.5 Simulator (`S02`, `S03`).
   - *Guidance:* Cross-verified all shared chrome metrics between `S01` and `S02`/`S03`; both match iOS 26 Liquid Glass geometry identically.
5. **Exact `+` Drawer Icon Artworks:**
   - *Unknown:* Official Apple PNGs for the expanded `+` drawer list were not individually hosted on `cdsassets.apple.com`, though the exact iOS 26 default item ordering (`Camera`, `Photos`, `Stickers`, `Polls`, `Audio`, `Send Later`, `Location`, `Backgrounds`) is verified across Apple Support and iOS 26 reviews.
   - *Guidance:* Render clean circular iOS-style colorful icon badges (`CupertinoIcons`) in the verified vertical left-aligned list order over a blurred conversation backdrop.
