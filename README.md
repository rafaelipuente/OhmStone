# OhmStone — Ohm's Law Calculator for Electricians

A 3D interactive Ohm's Law wheel rendered as a floating granite slab, paired with an Apple Liquid Glass calculator panel. Built with SwiftUI, SceneKit, and SwiftData.

## Requirements

- **Xcode 26+** (Swift 6.2, iOS 26 SDK)
- **iOS 26.0** minimum deployment target
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) for project generation

## Quick Start

```bash
brew install xcodegen        # if not already installed
cd "OHM's LAW iOS"
xcodegen generate
open OhmStone.xcodeproj
```

Select an iPhone simulator and press **⌘R**.

## Features

- **3D Ohm's Law Wheel** — SceneKit cylinder with PBR granite material, procedural texture fallback, engraved formula text with emissive glow, gentle floating/rotation animations
- **Liquid Glass Calculator** — Native `.glassEffect()` panel with specular highlights, slides up from the bottom with a scale transition when a quadrant is tapped
- **All 12 Formulas** — Solves for any of the four variables (P, V, I, R) from any valid pair of inputs
- **Unit Switching** — Toggle Current between A/mA and Resistance between Ω/kΩ; values are normalized to SI before solving
- **Pro Reference Guide** — In-app meter guide and legend, context-aware (highlights tips for the active quadrant)
- **Calculation History** — Last 5 results auto-saved via SwiftData, shown in the calculator panel
- **Haptic Feedback** — Tactile response on quadrant taps, button presses, and unit toggles

## Optional: PBR Textures

The app generates procedural granite textures by default. For photorealistic stone, drop real PBR maps into the asset catalog:

1. Download a free CC0 texture pack (e.g. [Granite015 from ambientCG](https://ambientcg.com/view?id=Granite015))
2. Add the Color, Normal, and Roughness JPGs to the corresponding `.imageset` folders in `OhmStone/Assets.xcassets/`
3. The code automatically prefers named assets over the procedural fallback

## Architecture

```
OhmStone/
├── OhmStoneApp.swift                 @main entry, SwiftData container
├── ContentView.swift                 Root ZStack: 3D scene + GlassEffectContainer
├── Models/
│   ├── OhmsQuadrant.swift            Enum (P, V, I, R): units, formulas, tips, legend
│   ├── OhmsCalculator.swift          All 12 Ohm's Law derivations + formatting
│   └── OhmsCalculation.swift         SwiftData @Model for history persistence
├── Views/
│   ├── OhmsWheelView.swift           UIViewRepresentable: SCNView, PBR slab, hit testing
│   ├── CalculatorPanelView.swift     Liquid Glass panel: inputs, unit toggle, results
│   └── ProReferenceView.swift        Meter guide + variable legend overlay
└── Assets.xcassets/                  App icon, colors, PBR texture placeholders
```

## Project Configuration

The project is managed via `project.yml` (XcodeGen). Key settings:

| Setting | Value |
|---|---|
| Deployment Target | iOS 26.0 |
| Swift Version | 6.2 |
| Device Family | iPhone + iPad |
| Frameworks | SwiftUI, SceneKit, SwiftData, CoreImage |
