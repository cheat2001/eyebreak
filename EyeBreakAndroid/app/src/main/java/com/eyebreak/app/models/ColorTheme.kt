package com.eyebreak.app.models

import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Brush

data class ColorTheme(
    val backgroundColorHex: String,
    val backgroundOpacity: Float = 0.75f,
    val textColorHex: String = "#FFFFFF",
    val textOpacity: Float = 0.95f,
    val secondaryTextColorHex: String = "#FFFFFF",
    val secondaryTextOpacity: Float = 0.75f,
    val accentColorHex: String,
    val accentOpacity: Float = 0.8f
) {
    val backgroundColor: Color get() = hexToColor(backgroundColorHex)
    val textColor: Color get() = hexToColor(textColorHex)
    val secondaryTextColor: Color get() = hexToColor(secondaryTextColorHex)
    val accentColor: Color get() = hexToColor(accentColorHex)

    fun backgroundGradient(): Brush = Brush.linearGradient(
        colors = listOf(
            backgroundColor.copy(alpha = backgroundOpacity),
            backgroundColor.copy(alpha = backgroundOpacity * 0.85f),
            backgroundColor.copy(alpha = backgroundOpacity * 0.9f)
        )
    )

    fun textGradient(): Brush = Brush.linearGradient(
        colors = listOf(
            textColor.copy(alpha = textOpacity),
            textColor.copy(alpha = textOpacity * 0.95f)
        )
    )

    companion object {
        val defaultTheme = ColorTheme(
            backgroundColorHex = "#5B7FCF",
            backgroundOpacity = 0.75f,
            textColorHex = "#FFFFFF",
            textOpacity = 0.95f,
            secondaryTextColorHex = "#FFFFFF",
            secondaryTextOpacity = 0.75f,
            accentColorHex = "#5DADE2",
            accentOpacity = 0.8f
        )

        val waterDefault = ColorTheme(
            backgroundColorHex = "#4D99CC",
            backgroundOpacity = 0.75f,
            accentColorHex = "#66CCFF",
            accentOpacity = 0.85f
        )

        fun randomTheme(): ColorTheme {
            val palette = RandomColorPalette.generate()
            return ColorTheme(
                backgroundColorHex = palette.primary,
                backgroundOpacity = 0.75f,
                accentColorHex = palette.accent,
                accentOpacity = 0.85f
            )
        }

        fun forId(id: String): ColorTheme =
            BuiltInTheme.all.find { it.id == id }?.theme ?: defaultTheme
    }
}

data class BuiltInTheme(
    val id: String,
    val name: String,
    val theme: ColorTheme
) {
    companion object {
        val all = listOf(
            BuiltInTheme("ocean", "Ocean", ColorTheme("#1F6FB2", accentColorHex = "#6FCBF2")),
            BuiltInTheme("forest", "Forest", ColorTheme("#1E7A4C", accentColorHex = "#7FDCA4")),
            BuiltInTheme("sunset", "Sunset", ColorTheme("#C2543A", accentColorHex = "#F7B267")),
            BuiltInTheme("lavender", "Lavender", ColorTheme("#6A4BB5", accentColorHex = "#C3B1F7")),
            BuiltInTheme("rose", "Rose", ColorTheme("#B33A6B", accentColorHex = "#F7B2CB")),
            BuiltInTheme("sand", "Sand", ColorTheme("#8A6A45", accentColorHex = "#EDD09C")),
            BuiltInTheme("midnight", "Midnight", ColorTheme("#1B2440", accentColorHex = "#8AA6FF")),
            BuiltInTheme("graphite", "Graphite", ColorTheme("#2B2F36", accentColorHex = "#B4BECC"))
        )

        fun named(id: String): BuiltInTheme? = all.find { it.id == id }
    }
}

data class RandomColorPalette(val primary: String, val accent: String) {
    companion object {
        private val palettes = listOf(
            RandomColorPalette("#FF6B6B", "#4ECDC4"),
            RandomColorPalette("#6C5CE7", "#FD79A8"),
            RandomColorPalette("#00B894", "#FDCB6E"),
            RandomColorPalette("#0984E3", "#00CEC9"),
            RandomColorPalette("#E17055", "#74B9FF"),
            RandomColorPalette("#FD7272", "#FFA502"),
            RandomColorPalette("#FF7979", "#FDCB6E"),
            RandomColorPalette("#FF6348", "#FF9FF3"),
            RandomColorPalette("#FF6B9D", "#FFC312"),
            RandomColorPalette("#5F27CD", "#00D2D3"),
            RandomColorPalette("#341F97", "#54A0FF"),
            RandomColorPalette("#2C3E50", "#3498DB"),
            RandomColorPalette("#1B9CFC", "#55E6C1"),
            RandomColorPalette("#6C5CE7", "#A29BFE"),
            RandomColorPalette("#00B894", "#55EFC4"),
            RandomColorPalette("#0984E3", "#74B9FF"),
            RandomColorPalette("#FF7675", "#FD79A8"),
            RandomColorPalette("#27AE60", "#F39C12"),
            RandomColorPalette("#16A085", "#E67E22"),
            RandomColorPalette("#2ECC71", "#F1C40F"),
            RandomColorPalette("#1ABC9C", "#E74C3C")
        )

        fun generate(): RandomColorPalette = palettes.random()
    }
}

fun hexToColor(hex: String): Color {
    val cleanHex = hex.removePrefix("#")
    return when (cleanHex.length) {
        6 -> {
            val r = cleanHex.substring(0, 2).toInt(16)
            val g = cleanHex.substring(2, 4).toInt(16)
            val b = cleanHex.substring(4, 6).toInt(16)
            Color(r, g, b)
        }
        8 -> {
            val a = cleanHex.substring(0, 2).toInt(16)
            val r = cleanHex.substring(2, 4).toInt(16)
            val g = cleanHex.substring(4, 6).toInt(16)
            val b = cleanHex.substring(6, 8).toInt(16)
            Color(r, g, b, a)
        }
        else -> Color.Blue
    }
}
