import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/practice.dart';

/// Identidad visual de Acordia, centralizada.
///
/// El carácter es el de una **sala de ensayo al anochecer**: madera y tinta
/// cálida como base, luz de escenario ámbar como color protagonista y un verde
/// agua frío para equilibrar. Nada de paleta generada automáticamente: los
/// [ColorScheme] están escritos a mano, color a color, para que la app no se
/// parezca a ninguna otra hecha con Material.
///
/// La tipografía son dos familias empaquetadas con la app: **Space Grotesk**
/// (familia `Display`) para títulos y nombres de acordes, y **Plus Jakarta
/// Sans** (familia `Body`) como voz de la interfaz.
class AppTheme {
  AppTheme._();

  static const String appName = 'Acordia';
  static const String tagline = 'Tu sala de ensayo';

  /// Familias tipográficas declaradas en `pubspec.yaml`.
  static const String displayFont = 'Display';
  static const String bodyFont = 'Body';

  // ---------------------------------------------------------------------------
  // Colores de marca
  // ---------------------------------------------------------------------------

  /// Ámbar de luz de escenario: el color protagonista.
  static const Color amber = Color(0xFFF5A524);

  /// Cobre cálido, para los momentos de energía.
  static const Color copper = Color(0xFFE8743C);

  /// Verde agua: el contrapunto frío (aciertos, estados tranquilos).
  static const Color teal = Color(0xFF3FC9BC);

  /// Degradado de marca: oro → ámbar → cobre. Logo, insignias y acentos.
  static const List<Color> brandGradient = [
    Color(0xFFFFC94D),
    Color(0xFFF5A524),
    Color(0xFFE8643C),
  ];

  /// Degradado frío, para lo que no debe competir con el ámbar.
  static const List<Color> coolGradient = [
    Color(0xFF3FC9BC),
    Color(0xFF2F9FB5),
  ];

  /// Compatibilidad: el acento cálido con el que se pintan brillos y avisos.
  static const Color accent = copper;

  // ---------------------------------------------------------------------------
  // Color por instrumento
  // ---------------------------------------------------------------------------

  /// Cada instrumento manda en su propia sección: su color tiñe las tarjetas,
  /// los diagramas, el marcador y los acentos mientras practicas, así que de un
  /// vistazo sabes dónde estás sin leer nada.
  ///
  /// Los tonos exactos no están elegidos a ojo: son el valor más vivo de cada
  /// familia que todavía llega a 4.5:1 de contraste con el texto que lleva
  /// encima, y a más de 3:1 contra la madera del fondo. Hay un test que lo
  /// comprueba, así que retocarlos "porque se ve mejor" lo pondrá en rojo.
  ///
  /// El reparto no es arbitrario. La guitarra se queda el ámbar porque es el
  /// color de la marca y el instrumento con el que nació Acordia; el bajo
  /// recibe un violeta que suena a graves y no compite con el oro; el piano, el
  /// azul; la batería, el naranja. El verde agua se queda libre a propósito,
  /// reservado para la voz y las herramientas.

  /// Guitarra: ámbar de escenario, el color de la casa.
  static const InstrumentSkin guitarSkin = InstrumentSkin(
    base: Color(0xFFF5A524),
    onBase: Color(0xFF2B1700),
    gradient: [Color(0xFFFFD166), Color(0xFFF5A524), Color(0xFFDE8E12)],
  );

  /// Bajo: violeta profundo. Hermano de la guitarra, pero más abajo.
  static const InstrumentSkin bassSkin = InstrumentSkin(
    base: Color(0xFF885FCF),
    onBase: Color(0xFFFFFFFF),
    gradient: [Color(0xFFB094EE), Color(0xFF885FCF), Color(0xFF653FA8)],
  );

  /// Piano: azul de marfil y laca.
  static const InstrumentSkin pianoSkin = InstrumentSkin(
    base: Color(0xFF3878C2),
    onBase: Color(0xFFFFFFFF),
    gradient: [Color(0xFF6BA5E8), Color(0xFF3878C2), Color(0xFF275A96)],
  );

  /// Batería: naranja cobre, el más físico de los cuatro.
  static const InstrumentSkin drumsSkin = InstrumentSkin(
    base: Color(0xFFE8743C),
    onBase: Color(0xFF2B1000),
    gradient: [Color(0xFFFF9F52), Color(0xFFE8743C), Color(0xFFC9541F)],
  );

  /// Herramientas (afinador, metrónomo…): el verde agua que se reservó a
  /// propósito, para que no se confundan con ningún instrumento.
  static const InstrumentSkin toolSkin = InstrumentSkin(
    base: Color(0xFF2F9FB5),
    onBase: Color(0xFFFFFFFF),
    gradient: [Color(0xFF5FE0D4), Color(0xFF3FC9BC), Color(0xFF2F9FB5)],
  );

  /// Todas las pieles, por nombre, para recorrerlas sin listarlas a mano:
  /// tests de contraste, pantallas de ajustes, leyendas de color.
  static const Map<String, InstrumentSkin> skins = {
    'guitarra': guitarSkin,
    'bajo': bassSkin,
    'piano': pianoSkin,
    'batería': drumsSkin,
  };

  /// El color que le toca a [instrument].
  ///
  /// Los instrumentos que aún no existen en [PracticeInstrument] ya tienen su
  /// piel escrita arriba: cuando entren, solo hay que añadirlos aquí.
  static InstrumentSkin skinOf(PracticeInstrument instrument) {
    switch (instrument) {
      case PracticeInstrument.guitarra:
        return guitarSkin;
      case PracticeInstrument.piano:
        return pianoSkin;
    }
  }

  // ---------------------------------------------------------------------------
  // Paletas escritas a mano
  // ---------------------------------------------------------------------------

  static const ColorScheme _dark = ColorScheme(
    brightness: Brightness.dark,
    primary: amber,
    onPrimary: Color(0xFF2B1700),
    primaryContainer: Color(0xFF6B4206),
    onPrimaryContainer: Color(0xFFFFDCA8),
    secondary: Color(0xFF4ECDC4),
    onSecondary: Color(0xFF00322E),
    secondaryContainer: Color(0xFF0C4A45),
    onSecondaryContainer: Color(0xFFB2F1EA),
    tertiary: Color(0xFFFF8A6B),
    onTertiary: Color(0xFF431300),
    tertiaryContainer: Color(0xFF7A2D12),
    onTertiaryContainer: Color(0xFFFFD6C8),
    error: Color(0xFFFF6B6B),
    onError: Color(0xFF3A0000),
    errorContainer: Color(0xFF7A1C1C),
    onErrorContainer: Color(0xFFFFD9D9),
    surface: Color(0xFF16120F),
    onSurface: Color(0xFFF3EAE1),
    onSurfaceVariant: Color(0xFFC3B2A4),
    surfaceContainerLowest: Color(0xFF100D0B),
    surfaceContainerLow: Color(0xFF1D1815),
    surfaceContainer: Color(0xFF241E1A),
    surfaceContainerHigh: Color(0xFF2D2621),
    surfaceContainerHighest: Color(0xFF382F29),
    surfaceTint: amber,
    outline: Color(0xFF8A7667),
    outlineVariant: Color(0xFF3E352E),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFF3EAE1),
    onInverseSurface: Color(0xFF26201C),
    inversePrimary: Color(0xFF845213),
  );

  static const ColorScheme _light = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFFB06A08),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFFFE1B2),
    onPrimaryContainer: Color(0xFF3B2000),
    secondary: Color(0xFF0E7C74),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFB6F0E9),
    onSecondaryContainer: Color(0xFF00302C),
    tertiary: Color(0xFFC1502B),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFFFDBCE),
    onTertiaryContainer: Color(0xFF3F1300),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF9DEDC),
    onErrorContainer: Color(0xFF410E0B),
    surface: Color(0xFFFCF8F3),
    onSurface: Color(0xFF221B15),
    onSurfaceVariant: Color(0xFF6D5D4E),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF7F1E8),
    surfaceContainer: Color(0xFFF2EADF),
    surfaceContainerHigh: Color(0xFFECE2D4),
    surfaceContainerHighest: Color(0xFFE5D9C9),
    surfaceTint: Color(0xFFB06A08),
    outline: Color(0xFF9A8673),
    outlineVariant: Color(0xFFDCCDB9),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF37302A),
    onInverseSurface: Color(0xFFFBF0E6),
    inversePrimary: Color(0xFFFFB95C),
  );

  // ---------------------------------------------------------------------------
  // Fondos
  // ---------------------------------------------------------------------------

  /// Madera/tinta del fondo, oscura y clara. La fuente única de la que sale el
  /// degradado de pantalla; cuando hay instrumento activo se tiñe hacia su color
  /// en [AppColors.forSkin], pero siempre parte de aquí.
  static const List<Color> _woodDark = [
    Color(0xFF1A1512),
    Color(0xFF13100E),
    Color(0xFF191310),
  ];
  static const List<Color> _woodLight = [
    Color(0xFFFFFBF5),
    Color(0xFFFBF5EC),
    Color(0xFFF7EFE3),
  ];

  /// Color de las tramas (cuerdas, pentagramas) que texturizan los fondos.
  static Color _textureColor(Brightness brightness) =>
      brightness == Brightness.dark
          ? Colors.white.withValues(alpha: 0.030)
          : const Color(0xFF6B4A1E).withValues(alpha: 0.045);

  // ---------------------------------------------------------------------------
  // Tipografía
  // ---------------------------------------------------------------------------

  static TextTheme _textTheme(ColorScheme scheme) {
    final onSurface = scheme.onSurface;
    final variant = scheme.onSurfaceVariant;

    TextStyle display(double size, {double spacing = -1, FontWeight w = FontWeight.w700}) =>
        TextStyle(
          fontFamily: displayFont,
          fontSize: size,
          fontWeight: w,
          letterSpacing: spacing,
          height: 1.08,
          color: onSurface,
        );

    TextStyle body(
      double size, {
      FontWeight w = FontWeight.w400,
      double spacing = 0,
      double height = 1.42,
      Color? color,
    }) =>
        TextStyle(
          fontFamily: bodyFont,
          fontSize: size,
          fontWeight: w,
          letterSpacing: spacing,
          height: height,
          color: color ?? onSurface,
        );

    return TextTheme(
      displayLarge: display(57, spacing: -2),
      displayMedium: display(45, spacing: -1.6),
      displaySmall: display(36, spacing: -1.2),
      headlineLarge: display(32, spacing: -1),
      headlineMedium: display(28, spacing: -0.8),
      headlineSmall: display(24, spacing: -0.6),
      titleLarge: display(21, spacing: -0.4),
      titleMedium: body(16.5, w: FontWeight.w800, spacing: -0.2, height: 1.25),
      titleSmall: body(14.5, w: FontWeight.w700, spacing: -0.1, height: 1.3),
      bodyLarge: body(16),
      bodyMedium: body(14.5),
      bodySmall: body(13, color: variant),
      labelLarge: body(14.5, w: FontWeight.w700, spacing: 0.1, height: 1.2),
      labelMedium: body(12.5, w: FontWeight.w600, spacing: 0.2, height: 1.2),
      labelSmall: body(11.5, w: FontWeight.w600, spacing: 0.3, height: 1.2),
    );
  }

  // ---------------------------------------------------------------------------
  // Temas
  // ---------------------------------------------------------------------------

  static ThemeData light({InstrumentSkin? skin}) =>
      themeFor(skin: skin, brightness: Brightness.light);
  static ThemeData dark({InstrumentSkin? skin}) =>
      themeFor(skin: skin, brightness: Brightness.dark);

  /// El tema de la app, opcionalmente teñido por el color de un instrumento.
  ///
  /// Con [skin] nulo es el tema de la casa (ámbar). Con una piel, el `primary`
  /// pasa a ser su color y el fondo se tiñe hacia él: como todo widget lee el
  /// color del tema, envolver una pantalla en `Theme(data: themeFor(skin: ...))`
  /// la re-tiñe entera sin tocar un solo widget. Esa es la fuente única.
  static ThemeData themeFor({
    InstrumentSkin? skin,
    required Brightness brightness,
  }) {
    final base = brightness == Brightness.dark ? _dark : _light;
    final scheme = skin == null
        ? base
        : base.copyWith(
            primary: skin.base,
            onPrimary: skin.onBase,
            surfaceTint: skin.base,
          );
    return _build(scheme, skin: skin);
  }

  static ThemeData _build(ColorScheme scheme, {InstrumentSkin? skin}) {
    final text = _textTheme(scheme);
    final dark = scheme.brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      extensions: [AppColors.forSkin(skin, scheme.brightness)],
      scaffoldBackgroundColor: scheme.surface,
      fontFamily: bodyFont,
      textTheme: text,
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: StudioPageTransitionsBuilder(),
          TargetPlatform.iOS: StudioPageTransitionsBuilder(),
          TargetPlatform.windows: StudioPageTransitionsBuilder(),
          TargetPlatform.macOS: StudioPageTransitionsBuilder(),
          TargetPlatform.linux: StudioPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: text.titleLarge?.copyWith(fontSize: 22),
        // Con la barra transparente, Flutter no acierta a adivinar de qué color
        // pintar la hora y la batería del sistema: se lo decimos nosotros, que
        // sabemos si el fondo es madera clara u oscura.
        systemOverlayStyle: dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primary.withValues(alpha: dark ? 0.22 : 0.18),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return text.labelMedium?.copyWith(
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primary.withValues(alpha: dark ? 0.22 : 0.18),
        selectedIconTheme: IconThemeData(color: scheme.primary, size: 24),
        unselectedIconTheme:
            IconThemeData(color: scheme.onSurfaceVariant, size: 24),
        selectedLabelTextStyle: text.labelMedium?.copyWith(
          color: scheme.primary,
          fontWeight: FontWeight.w800,
        ),
        unselectedLabelTextStyle: text.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      cardTheme: CardThemeData(
        clipBehavior: Clip.antiAlias,
        elevation: dark ? 0 : 3,
        shadowColor: scheme.shadow.withValues(alpha: 0.10),
        surfaceTintColor: Colors.transparent,
        color: dark ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant, width: 1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          side: BorderSide(color: scheme.outlineVariant, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(textStyle: text.labelLarge),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(text.labelLarge),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        labelStyle: text.labelMedium,
        backgroundColor: scheme.surfaceContainerHigh,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? scheme.surfaceContainer : scheme.surfaceContainerLowest,
        hintStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        labelStyle: text.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        inactiveTrackColor: scheme.primary.withValues(alpha: 0.18),
        thumbColor: scheme.primary,
        overlayColor: scheme.primary.withValues(alpha: 0.12),
        trackHeight: 6,
        valueIndicatorTextStyle: text.labelMedium?.copyWith(
          color: scheme.onPrimary,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? scheme.onPrimary : null),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? scheme.primary : null),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: BorderRadius.circular(10),
        ),
        textStyle: text.labelSmall?.copyWith(color: scheme.onInverseSurface),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.primary.withValues(alpha: 0.18),
      ),
    );
  }
}

/// Transición de página propia de Acordia: la pantalla nueva **sube y
/// crece** desde un 96 % con un fundido, mientras la anterior se hunde un poco
/// y se apaga. Da una sensación de capas, como cambiar de pedal en una
/// pedalera, en lugar del deslizamiento estándar de la plataforma.
class StudioPageTransitionsBuilder extends PageTransitionsBuilder {
  const StudioPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final enter = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final exit = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return AnimatedBuilder(
      animation: exit,
      builder: (context, inner) {
        // La pantalla que se va: se encoge levemente y se apaga.
        return Transform.scale(
          scale: 1 - 0.035 * exit.value,
          child: Opacity(opacity: 1 - 0.35 * exit.value, child: inner),
        );
      },
      child: AnimatedBuilder(
        animation: enter,
        builder: (context, inner) {
          final t = enter.value;
          return Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, (1 - t) * 26),
              child: Transform.scale(scale: 0.96 + 0.04 * t, child: inner),
            ),
          );
        },
        child: child,
      ),
    );
  }
}

/// La identidad de color de un instrumento.
///
/// No es solo un color: es el degradado con el que se pintan sus iconos, el
/// tono sobre el que se escribe, y los tintes suaves con los que se tiñen
/// fondos y bordes sin romper el tema general.
class InstrumentSkin {
  const InstrumentSkin({
    required this.base,
    required this.onBase,
    required this.gradient,
  });

  /// El color protagonista: bordes, marcadores, acentos.
  final Color base;

  /// Lo que se lee *encima* de [base] o del degradado.
  final Color onBase;

  /// Degradado para superficies grandes: iconos, insignias, cabeceras.
  final List<Color> gradient;

  /// [base] mezclado con la superficie del tema, para fondos sutiles.
  ///
  /// Así un acorde de piano no pinta un azul plano sobre la madera: pinta una
  /// madera con un azul dentro.
  Color tint(ColorScheme scheme, [double amount = 0.12]) =>
      Color.lerp(scheme.surface, base, amount)!;

  /// [base] oscurecido, para el canto inferior de los botones táctiles.
  Color edge([double amount = 0.34]) =>
      Color.lerp(base, const Color(0xFF000000), amount)!;
}

/// Los colores propios de Acordia que **no** caben en un [ColorScheme] de
/// Material: el degradado de fondo, la trama, los focos y el acento de marca.
///
/// Van dentro del [ThemeData] como extensión, así que viajan con cualquier
/// `Theme(...)` que envuelva una pantalla. Gracias a eso, re-teñir toda la
/// interfaz por instrumento es cambiar el tema una vez, no tocar cada widget:
/// el fondo, la marca y los focos leen de aquí igual que los botones leen el
/// `primary`. Una sola fuente de verdad para el color.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.backgroundGradient,
    required this.texture,
    required this.glow,
    required this.accent,
    required this.accentGradient,
  });

  /// Colores del degradado de pantalla (de esquina a esquina).
  final List<Color> backgroundGradient;

  /// Color de las cuerdas y la marca de agua del fondo.
  final Color texture;

  /// Los tres focos de escenario que derivan por el fondo.
  final List<Color> glow;

  /// El color protagonista: logotipo, insignias, acentos de marca.
  final Color accent;

  /// Degradado del acento, para iconos e insignias grandes.
  final List<Color> accentGradient;

  /// Deriva la paleta de un instrumento (o la de la casa si [skin] es nulo).
  ///
  /// La madera no se vuelve azul plano: se **tiñe** un pelín hacia el color del
  /// instrumento, así un fondo de piano es madera con azul dentro, no una pared
  /// azul. El verde agua se conserva como tercer foco, de contrapunto frío.
  factory AppColors.forSkin(InstrumentSkin? skin, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final wood = dark ? AppTheme._woodDark : AppTheme._woodLight;
    final texture = AppTheme._textureColor(brightness);

    if (skin == null) {
      return AppColors(
        backgroundGradient: wood,
        texture: texture,
        glow: const [AppTheme.amber, AppTheme.copper, AppTheme.teal],
        accent: AppTheme.amber,
        accentGradient: AppTheme.brandGradient,
      );
    }
    return AppColors(
      backgroundGradient: [
        for (final c in wood) Color.lerp(c, skin.base, dark ? 0.10 : 0.07)!,
      ],
      texture: texture,
      glow: [skin.gradient.first, skin.base, AppTheme.teal],
      accent: skin.base,
      accentGradient: skin.gradient,
    );
  }

  @override
  AppColors copyWith({
    List<Color>? backgroundGradient,
    Color? texture,
    List<Color>? glow,
    Color? accent,
    List<Color>? accentGradient,
  }) {
    return AppColors(
      backgroundGradient: backgroundGradient ?? this.backgroundGradient,
      texture: texture ?? this.texture,
      glow: glow ?? this.glow,
      accent: accent ?? this.accent,
      accentGradient: accentGradient ?? this.accentGradient,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    List<Color> lerpList(List<Color> a, List<Color> b) => [
          for (var i = 0; i < a.length && i < b.length; i++)
            Color.lerp(a[i], b[i], t)!,
        ];
    return AppColors(
      backgroundGradient: lerpList(backgroundGradient, other.backgroundGradient),
      texture: Color.lerp(texture, other.texture, t)!,
      glow: lerpList(glow, other.glow),
      accent: Color.lerp(accent, other.accent, t)!,
      accentGradient: lerpList(accentGradient, other.accentGradient),
    );
  }

  /// Atajo: la paleta de colores propia del tema actual.
  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>()!;
}
