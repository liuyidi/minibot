package me.liuyidi.minibot.client

/** Shared mutable token for SessionsApi without capturing `this` in init. */
internal class TokenBox {
    @Volatile
    var token: String = ""
}
