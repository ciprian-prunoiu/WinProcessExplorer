unit mySkiaControls.Types;

// Centralizes shared enumerations and default dark-theme color constants used across
// the mySkiaControls component suite (primarily TSkCard and TSkIcons). Keeping these
// definitions in a dedicated types unit avoids circular dependencies between controls.

interface

uses
  System.UITypes;

type
  /// <summary>Identifies the built-in vector icon displayed by TSkCard, or selects
  /// no icon (sciNone) / user-supplied SVG markup (sciCustom).</summary>
  TSkCardIcon = (
    sciNone,        // No icon is rendered on the card.
    sciCPU,         // Processor / CPU chip symbol.
    sciMemory,      // RAM / memory module symbol.
    sciDisk,        // Storage drive (HDD/SSD) symbol.
    sciNetwork,     // Signal / bar-chart network symbol.
    sciDatabase,    // Cylinder database symbol.
    sciProcess,     // Running application / process window symbol.
    sciTemperature, // Thermometer symbol for thermal metrics.
    sciPower,       // Power button symbol for energy metrics.
    sciCustom       // Renders custom SVG XML provided via TSkCard.IconSvg.
  );

  /// <summary>Determines how an SVG icon's colors are applied during Skia rendering.</summary>
  TSkIconColorMode = (
    icmTint,      // Recolors the entire SVG alpha mask with the control's IconColor using SrcIn blending.
    icmOriginal   // Preserves the native fill/stroke colors embedded inside the SVG source.
  );

  /// <summary>Controls the spatial placement of the icon relative to the card's text block.</summary>
  TSkIconPosition = (
    ipLeft,  // Icon sits on the left side, vertically centered.
    ipRight, // Icon sits on the right side, vertically centered.
    ipTop    // Icon sits at the top edge, horizontally centered above the text.
  );

const
  /// <summary>Default dark slate background fill color for card surfaces (#191F2B).</summary>
  SkDefaultBackground    = TAlphaColor($FF191F2B);
  /// <summary>Default subtle outline stroke color for card borders (#2A3445).</summary>
  SkDefaultBorder        = TAlphaColor($FF2A3445);
  /// <summary>Default muted gray-blue color for card title headings (#8D9AAF).</summary>
  SkDefaultTitleColor    = TAlphaColor($FF8D9AAF);
  /// <summary>Default high-contrast off-white color for primary metric values (#E8EDF5).</summary>
  SkDefaultValueColor    = TAlphaColor($FFE8EDF5);
  /// <summary>Default secondary text color for card subtitles (#8D9AAF).</summary>
  SkDefaultSubtitleColor = TAlphaColor($FF8D9AAF);
  /// <summary>Default vibrant blue accent color for icons and highlights (#4C9DFF).</summary>
  SkDefaultAccent        = TAlphaColor($FF4C9DFF);

implementation

end.

