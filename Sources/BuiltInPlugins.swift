import Foundation

/// Apple's own Logic Pro / GarageBand plugins. macOS doesn't list these anywhere an app can read,
/// so the names are built in. Anything found on disk is always shown as well, so a plugin missing
/// from this list still appears once it has saved settings.
enum BuiltInPlugins {
    static let logic: [String] = [
        // Amps and pedals
        "Amp Designer", "Bass Amp Designer", "Pedalboard",
        // Delay
        "Delay Designer", "Echo", "Sample Delay", "Stereo Delay", "Tape Delay",
        // Distortion
        "Bitcrusher", "ChromaGlow", "Clip Distortion", "Distortion", "Distortion II", "Overdrive", "Phase Distortion",
        // Dynamics
        "Adaptive Limiter", "Compressor", "DeEsser 2", "Enveloper", "Expander", "Limiter", "Multipressor",
        "Noise Gate", "Surround Compressor",
        // EQ
        "Channel EQ", "Linear Phase EQ", "Match EQ", "Single Band EQ",
        "Vintage Console EQ", "Vintage Graphic EQ", "Vintage Tube EQ",
        // Filter
        "AutoFilter", "EVOC 20 Filterbank", "EVOC 20 TrackOscillator", "Fuzz-Wah", "Spectral Gate",
        // Imaging
        "Binaural Post-Processing", "Direction Mixer", "Stereo Spread",
        // Metering
        "BPM Counter", "Correlation Meter", "Level Meter", "Loudness Meter", "MultiMeter", "Tuner",
        // Modulation
        "Chorus", "Ensemble", "Flanger", "Microphaser", "Modulation Delay", "Phaser", "Ringshifter",
        "Rotor Cabinet", "Scanner Vibrato", "Spreader", "Tremolo",
        // Multi effects
        "Beat Breaker", "Phat FX", "Remix FX", "Step FX",
        // Pitch
        "Pitch Correction", "Pitch Shifter", "Vocal Transformer",
        // Reverb
        "ChromaVerb", "EnVerb", "PlatinumVerb", "SilverVerb", "Space Designer",
        // Specialized and utility
        "Exciter", "Grooveshifter", "SubBass", "Denoiser", "Gain", "Test Oscillator", "Mastering Assistant",
        // Instruments
        "Alchemy", "Drum Kit Designer", "Drum Machine Designer", "EFM1", "ES1", "ES2", "ES E", "ES M", "ES P",
        "EVOC 20 PolySynth", "Klopfgeist", "Quick Sampler", "Retro Synth", "Sample Alchemy", "Sampler",
        "Sculpture", "Studio Bass", "Studio Horns", "Studio Piano", "Studio Strings", "Ultrabeat",
        "Vintage B3", "Vintage Clav", "Vintage Electric Piano", "Vintage Mellotron",
        // MIDI effects
        "Arpeggiator", "Chord Trigger", "Modifier", "Modulator", "Note Repeater", "Randomizer",
        "Scripter", "Transposer", "Velocity Processor"
    ]

    /// The subset GarageBand includes (used when Logic isn't installed).
    static let garageBand: Set<String> = [
        "Amp Designer", "Bass Amp Designer", "Pedalboard",
        "Echo", "Stereo Delay", "Tape Delay",
        "Bitcrusher", "Distortion", "Overdrive",
        "Compressor", "DeEsser 2", "Noise Gate", "Limiter",
        "Channel EQ", "AutoFilter",
        "Chorus", "Flanger", "Phaser", "Tremolo", "Rotor Cabinet",
        "Pitch Correction", "Vocal Transformer",
        "ChromaVerb", "Space Designer", "PlatinumVerb", "SilverVerb",
        "Gain",
        "Alchemy", "Drum Kit Designer", "Drum Machine Designer", "Quick Sampler", "Retro Synth", "Sampler",
        "Studio Bass", "Studio Horns", "Studio Piano", "Studio Strings",
        "Vintage B3", "Vintage Clav", "Vintage Electric Piano", "Vintage Mellotron",
        "Arpeggiator"
    ]
}
