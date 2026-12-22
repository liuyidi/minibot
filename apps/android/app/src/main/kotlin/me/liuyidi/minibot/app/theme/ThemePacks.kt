package me.liuyidi.minibot.app.theme

import androidx.compose.ui.graphics.Color

enum class ThemePack(
    val id: String,
    val displayNameZh: String,
    val descriptionZh: String,
    val swatches: List<Color>,
) {
    Brand(
        id = "brand",
        displayNameZh = "Mini",
        descriptionZh = "白底 / 近黑字，黑主按钮",
        swatches = listOf(Color(0xFF080808), Color(0xFFFFFFFF), Color(0xFFF5F5F5)),
    ),
    Claude(
        id = "claude",
        displayNameZh = "Claude",
        descriptionZh = "暖奶油 / 橄榄石墨，陶土强调",
        swatches = listOf(Color(0xFFC96442), Color(0xFFFAF9F5), Color(0xFF141413)),
    ),
    Codex(
        id = "codex",
        displayNameZh = "Codex",
        descriptionZh = "冷白 / 石墨，墨色强调",
        swatches = listOf(Color(0xFF1A1C1F), Color(0xFFFFFFFF), Color(0xFFF4F4F4)),
    );

    val displayNameEn: String get() = displayNameZh

    fun palette(dark: Boolean): BrandPalette = when (this) {
        Brand -> if (dark) BrandPalette.Dark else BrandPalette.Light
        Claude -> if (dark) BrandPalette.ClaudeDark else BrandPalette.ClaudeLight
        Codex -> if (dark) BrandPalette.CodexDark else BrandPalette.CodexLight
    }

    companion object {
        fun fromId(id: String): ThemePack = entries.firstOrNull { it.id == id } ?: Brand
    }
}
