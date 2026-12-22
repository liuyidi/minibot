package me.liuyidi.minibot.app.theme

import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

private val MinibotShapes = Shapes(
    extraSmall = RoundedCornerShape(6.dp),
    small = RoundedCornerShape(10.dp),
    medium = RoundedCornerShape(12.dp),
    large = RoundedCornerShape(16.dp),
    extraLarge = RoundedCornerShape(18.dp),
)

private fun minibotTypography(brand: BrandPalette) = Typography(
    headlineLarge = TextStyle(color = brand.heading, fontSize = 28.sp, fontWeight = FontWeight.Bold),
    headlineMedium = TextStyle(color = brand.heading, fontSize = 24.sp, fontWeight = FontWeight.SemiBold),
    titleLarge = TextStyle(color = brand.heading, fontSize = 18.sp, fontWeight = FontWeight.SemiBold),
    titleMedium = TextStyle(color = brand.text, fontSize = 16.sp, fontWeight = FontWeight.SemiBold),
    bodyLarge = TextStyle(color = brand.text, fontSize = 16.sp, fontWeight = FontWeight.Normal),
    bodyMedium = TextStyle(color = brand.text, fontSize = 14.sp, fontWeight = FontWeight.Normal),
    bodySmall = TextStyle(color = brand.textSecondary, fontSize = 13.sp, fontWeight = FontWeight.Normal),
    labelLarge = TextStyle(color = brand.text, fontSize = 14.sp, fontWeight = FontWeight.SemiBold),
    labelMedium = TextStyle(color = brand.textSecondary, fontSize = 13.sp, fontWeight = FontWeight.Medium),
    labelSmall = TextStyle(color = brand.textSecondary, fontSize = 12.sp, fontWeight = FontWeight.Medium),
)

@Composable
fun MinibotTheme(
    darkTheme: Boolean,
    pack: ThemePack = ThemePack.Brand,
    content: @Composable () -> Unit,
) {
    val brand = pack.palette(darkTheme)
    val colors = if (darkTheme) {
        darkColorScheme(
            primary = brand.primary,
            onPrimary = brand.onPrimary,
            background = brand.background,
            onBackground = brand.text,
            surface = brand.card,
            onSurface = brand.text,
            surfaceVariant = brand.lightGray,
            onSurfaceVariant = brand.textSecondary,
            outline = brand.border,
            error = brand.red,
        )
    } else {
        lightColorScheme(
            primary = brand.primary,
            onPrimary = brand.onPrimary,
            background = brand.background,
            onBackground = brand.text,
            surface = brand.card,
            onSurface = brand.text,
            surfaceVariant = brand.lightGray,
            onSurfaceVariant = brand.textSecondary,
            outline = brand.border,
            error = brand.red,
        )
    }
    CompositionLocalProvider(LocalBrand provides brand) {
        MaterialTheme(
            colorScheme = colors,
            typography = minibotTypography(brand),
            shapes = MinibotShapes,
            content = content,
        )
    }
}
