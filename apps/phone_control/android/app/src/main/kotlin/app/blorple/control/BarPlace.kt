package app.blorple.control

/** Where the user put the bar: [gap] pixels from the top or bottom end. */
internal data class BarPlace(val atTop: Boolean, val gap: Int) {
    /**
     * The top edge of a bar of [height] between [first] and [last], and above
     * [keys], where an open keyboard starts.
     */
    fun top(height: Int, first: Int, last: Int, keys: Int = last): Int {
        val wanted = if (atTop) first + gap else last - gap - height
        return wanted.coerceAtMost(minOf(last, keys) - height).coerceAtLeast(first)
    }

    companion object {
        /** Counted from the nearer end, so that the bar grows away from it. */
        fun at(top: Int, height: Int, first: Int, last: Int): BarPlace {
            val above = top - first
            val below = last - top - height
            return if (above <= below) BarPlace(true, above) else BarPlace(false, below)
        }
    }
}
