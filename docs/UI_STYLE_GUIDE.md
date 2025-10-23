# UI Style Guide

This project uses three core UI patterns across all screens:

- Gradient backgrounds powered by `GradientThemeProvider`
- Glassmorphism cards and surfaces via `GlassCard`/`GlasmorphicContainer`
- Responsive typography via `ResponsiveTypography`

## Use GradientScaffold

Wrap screens with `GradientScaffold` to get a consistent animated gradient background and optional max-width layouts.

Example:

```
return GradientScaffold(
  appBar: AppBar(title: Text('Title', style: glassTextStyle(ResponsiveTypography.headline1(context), color: Colors.white))),
  body: YourBodyWidget(),
);
```

## Prefer GlassCard for content blocks

Use `GlassCard` to present content sections instead of plain `Card` or `Container` when on gradient backgrounds.

```
GlassCard(
  child: Padding(
    padding: const EdgeInsets.all(16),
    child: Column(children: [...]),
  ),
)
```

`glassTextStyle` helps readability on gradients by adding subtle text shadow.

## Responsive Typography

Use `ResponsiveTypography` styles for all text. They scale across mobile/tablet/desktop.

```
Text('Heading', style: ResponsiveTypography.headline2(context))
Text('Body', style: ResponsiveTypography.body1(context))
```

## Migration checklist

- Replace `Scaffold` + manual gradient Container with `GradientScaffold`.
- Replace `Card`/opaque containers with `GlassCard` where appropriate.
- Update text styles to `ResponsiveTypography` and apply `glassTextStyle` for titles on gradients.
- Keep buttons high-contrast (e.g., `AppTheme.primaryColor`).

## Notes

- For lists/grids, wrap sections with `GlassCard` or use `GlasmorphicContainer` for floating panels.
- App bars should be transparent to reveal the gradient.
- Avoid heavy opacity overlays that dim the gradient excessively.
