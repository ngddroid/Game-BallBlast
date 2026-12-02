package com.ngstudio.roverblaster.ui.theme

import androidx.compose.runtime.Immutable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.ExperimentalTextApi
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontVariation
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp
import com.ngstudio.roverblaster.R

/** Papercraft palette (same values as the Godot paper kit). */
object Ink {
    val Ink = Color(0xFF2B2340)
    val Ink2 = Color(0xFF7A6C82)
    val Cream = Color(0xFFFFF8EC)
    val Paper = Color(0xFFEFE4CF)
    val Shadow = Color(0xFF3B2235)
    val Coral = Color(0xFFFF6B5B)
    val CoralDark = Color(0xFFC94A3E)
    val Teal = Color(0xFF1FA39A)
    val Mustard = Color(0xFFFFC23D)
    val Plum = Color(0xFF8E63C9)
    val Sky = Color(0xFF5BB4F5)
    val Leaf = Color(0xFF4FB477)
    val Rose = Color(0xFFF27BAA)
    val Poppy = Color(0xFFF0525D)
}

/** Card-stock colours: cut-edge highlight, face, lip (thickness) and text outline. */
@Immutable
data class PaperStyle(val hi: Color, val face: Color, val lip: Color, val outline: Color, val text: Color = Color(0xFFFFF8EC))

object Styles {
    val Gold = PaperStyle(Color(0xFFFFE3A0), Color(0xFFFFC23D), Color(0xFFC98F12), Color(0xFF8A5A00))
    val Green = PaperStyle(Color(0xFFB8EBC6), Color(0xFF4FB477), Color(0xFF2E7D4F), Color(0xFF1E5434))
    val Blue = PaperStyle(Color(0xFFC2E3FC), Color(0xFF5BB4F5), Color(0xFF2F7FBF), Color(0xFF1F4F80))
    val Coral = PaperStyle(Color(0xFFFFC1B9), Color(0xFFFF6B5B), Color(0xFFC94A3E), Color(0xFF8A2E25))
    val Red = PaperStyle(Color(0xFFFFB8BD), Color(0xFFF0525D), Color(0xFFA8303A), Color(0xFF6E1A21))
    val Purple = PaperStyle(Color(0xFFD9C6F2), Color(0xFF8E63C9), Color(0xFF5E3D8C), Color(0xFF3F2760))
    val Grey = PaperStyle(Color(0xFFF1EADB), Color(0xFFC9BEA8), Color(0xFF9A8E78), Color(0xFF4A4234))
    val Cream = PaperStyle(Color(0xFFFFFFFF), Color(0xFFFFF8EC), Color(0xFFD9CCB3), Color(0xFF2B2340), Color(0xFF2B2340))
    val Dark = PaperStyle(Color(0xFF6E6290), Color(0xFF3B3466), Color(0xFF231E40), Color(0xFF120E1C))
    val Teal = PaperStyle(Color(0xFFB2EDE6), Color(0xFF1FA39A), Color(0xFF137A73), Color(0xFF0D524D))
}

/** One of the six menu themes bought in the Shop (ids match the save file). */
@Immutable
data class MenuTheme(
    val id: String, val name: String, val light: Boolean,
    val sky: List<Color>, val ink: Color, val ink2: Color, val bar: Color, val accent: Color,
    val card: PaperStyle, val hills: Int, val price: Int,
)

object Themes {
    val Sky = MenuTheme("sky", "Meadow", true, listOf(Color(0xFFFFE7C2), Color(0xFFFFD6AE), Color(0xFFFFBE95)),
        Ink.Ink, Ink.Ink2, Ink.Cream, Ink.Coral, Styles.Cream, R.drawable.pu_hills_sky, 0)
    val Galaxy = MenuTheme("galaxy", "Night Paper", false, listOf(Color(0xFF26224A), Color(0xFF332D63), Color(0xFF4A4180)),
        Color(0xFFFFF8EC), Color(0xFFCFC6EA), Color(0xFF3B3466), Ink.Mustard,
        PaperStyle(Color(0xFF6E6290), Color(0xFF4A4280), Color(0xFF2A2452), Color(0xFF120E1C), Color(0xFFFFF8EC)), R.drawable.pu_hills_galaxy, 1500)
    val Candy = MenuTheme("candy", "Bubblegum", true, listOf(Color(0xFFFFE6F0), Color(0xFFFFD0E2), Color(0xFFFFB3CF)),
        Color(0xFF4A1F3A), Color(0xFF8E5C78), Ink.Cream, Ink.Rose,
        PaperStyle(Color.White, Color(0xFFFFF3F7), Color(0xFFE9BFD0), Color(0xFF4A1F3A), Color(0xFF4A1F3A)), R.drawable.pu_hills_candy, 2500)
    val Ocean = MenuTheme("ocean", "Seaside", true, listOf(Color(0xFFE2F6FF), Color(0xFFC3EAFA), Color(0xFF9FD8F0)),
        Color(0xFF173A52), Color(0xFF4E7189), Ink.Cream, Color(0xFF2F7FBF),
        PaperStyle(Color.White, Color(0xFFF2FBFF), Color(0xFFB9DCEA), Color(0xFF173A52), Color(0xFF173A52)), R.drawable.pu_hills_ocean, 4000)
    val Lava = MenuTheme("lava", "Ember", false, listOf(Color(0xFF3A1520), Color(0xFF55202A), Color(0xFF7A2E35)),
        Color(0xFFFFF1E6), Color(0xFFF2C9BE), Color(0xFF6E2E35), Color(0xFFFF9F43),
        PaperStyle(Color(0xFF9A4A4A), Color(0xFF6E2E35), Color(0xFF45161D), Color(0xFF200A0E), Color(0xFFFFF1E6)), R.drawable.pu_hills_lava, 6000)
    val Mint = MenuTheme("mint", "Mint Leaf", true, listOf(Color(0xFFEEFFF6), Color(0xFFD2F7E6), Color(0xFFAFEDD3)),
        Color(0xFF173F36), Color(0xFF4C7A6E), Ink.Cream, Ink.Teal,
        PaperStyle(Color.White, Color(0xFFF1FFF8), Color(0xFFB6E2CF), Color(0xFF173F36), Color(0xFF173F36)), R.drawable.pu_hills_mint, 6000)
    val All = listOf(Sky, Galaxy, Candy, Ocean, Lava, Mint)
    fun byId(id: String?) = All.firstOrNull { it.id == id } ?: Sky
}

val LocalMenuTheme = staticCompositionLocalOf { Themes.Sky }

@OptIn(ExperimentalTextApi::class)
private fun fredoka(w: Int) = Font(R.font.fredoka, FontWeight(w), variationSettings = FontVariation.Settings(FontVariation.weight(w)))

@OptIn(ExperimentalTextApi::class)
private fun nunito(w: Int) = Font(R.font.nunito, FontWeight(w), variationSettings = FontVariation.Settings(FontVariation.weight(w)))

/** Rounded cut-paper display face (titles, buttons, numbers). */
val Fredoka = FontFamily(fredoka(500), fredoka(600), fredoka(700))

/** Body text. */
val Nunito = FontFamily(nunito(600), nunito(700), nunito(800), nunito(900))

object Type {
    val Hero = TextStyle(fontFamily = Fredoka, fontWeight = FontWeight(700), fontSize = 40.sp, lineHeight = 44.sp)
    val Display = TextStyle(fontFamily = Fredoka, fontWeight = FontWeight(700), fontSize = 30.sp, lineHeight = 34.sp)
    val Title = TextStyle(fontFamily = Fredoka, fontWeight = FontWeight(600), fontSize = 22.sp, lineHeight = 26.sp)
    val Button = TextStyle(fontFamily = Fredoka, fontWeight = FontWeight(700), fontSize = 20.sp, lineHeight = 22.sp)
    val Number = TextStyle(fontFamily = Fredoka, fontWeight = FontWeight(700), fontSize = 17.sp, lineHeight = 20.sp)
    val Label = TextStyle(fontFamily = Nunito, fontWeight = FontWeight(900), fontSize = 11.sp, lineHeight = 14.sp, letterSpacing = 1.6.sp)
    val Body = TextStyle(fontFamily = Nunito, fontWeight = FontWeight(700), fontSize = 14.sp, lineHeight = 19.sp)
    val BodyStrong = TextStyle(fontFamily = Nunito, fontWeight = FontWeight(800), fontSize = 15.sp, lineHeight = 20.sp)
    val Small = TextStyle(fontFamily = Nunito, fontWeight = FontWeight(800), fontSize = 11.5.sp, lineHeight = 15.sp)
}
