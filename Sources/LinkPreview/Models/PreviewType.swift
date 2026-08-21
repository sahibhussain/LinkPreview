public enum PreviewType: String, Codable, Sendable {

    case product, website, article, book, profile, unknown

    case movie = "video.movie"
    case tvShow = "video.tv_show"
    case video = "video.other"

    case song = "music.song"
    case album = "music.album"
    case playlist = "music.playlist"
    case radioStation = "music.radio_station"

}
