package com.ngstudio.roverblaster.audio

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.SoundPool
import com.ngstudio.roverblaster.R

/**
 * Menu sounds (SoundPool, low latency) and the looping menu music. Battle audio is played by Godot.
 * Volumes follow the Music and Sound FX settings.
 */
class MenuAudio(private val ctx: Context) {
    private val attrs = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()
    private val pool = SoundPool.Builder().setMaxStreams(6).setAudioAttributes(attrs).build()
    private val ids = HashMap<String, Int>()
    private var music: MediaPlayer? = null
    private var musicWanted = false
    var sfxVolume = 0.9f
    var musicVolume = 0.8f
        set(v) {
            field = v
            music?.setVolume(v * 0.6f, v * 0.6f)
        }

    init {
        val res = ctx.resources
        for (name in NAMES) {
            val id = res.getIdentifier("sfx_$name", "raw", ctx.packageName)
            if (id != 0) ids[name] = pool.load(ctx, id, 1)
        }
    }

    fun play(name: String, pitch: Float = 1f) {
        val id = ids[name] ?: return
        if (sfxVolume <= 0.01f) return
        pool.play(id, sfxVolume, sfxVolume, 1, 0, pitch)
    }

    /** Starts (or keeps) the menu music. */
    fun startMusic() {
        musicWanted = true
        val m = music ?: MediaPlayer.create(ctx, R.raw.music_menu)?.also {
            it.isLooping = true
            music = it
        } ?: return
        m.setVolume(musicVolume * 0.6f, musicVolume * 0.6f)
        if (!m.isPlaying) m.start()
    }

    fun stopMusic() {
        musicWanted = false
        music?.let { if (it.isPlaying) it.pause() }
    }

    fun onPause() {
        music?.let { if (it.isPlaying) it.pause() }
    }

    fun onResume() {
        if (musicWanted) startMusic()
    }

    fun release() {
        pool.release()
        music?.release()
        music = null
    }

    private companion object {
        val NAMES = listOf("ui_tap", "ui_back", "ui_open", "ui_close", "ui_tab", "ui_error", "coin_burst", "unlock", "purchase",
            "upgrade", "reward_claim", "chest_open", "star_1", "star_2", "star_3", "countup", "gem", "coin")
    }
}
