# Run from the repository root. The database and track-level exports stay local.
build <- function(file) {
  dir.create("output",showWarnings=FALSE)
  fields <- c("track_id","artists","album_name","track_name","track_genre",
              "popularity","duration_ms","loudness","energy","danceability","valence",
              "speechiness","acousticness","instrumentalness","liveness","tempo")
  raw <- read.csv(file, encoding="UTF-8", na.strings=NULL, colClasses="character",
                  check.names=FALSE, row.names=NULL)[fields]
  raw[6:16] <- lapply(raw[6:16],as.numeric)
  stopifnot(nrow(raw)==114000, all(nzchar(trimws(raw$track_id))),
            all(nzchar(trimws(raw$track_genre))), all(is.finite(as.matrix(raw[6:16]))),
            all(raw$popularity>=0 & raw$popularity<=100), all(raw$duration_ms>=0),
            all(raw$tempo>=0), all(raw[9:15]>=0 & raw[9:15]<=1))
  db <- DBI::dbConnect(RSQLite::SQLite(),":memory:")
  on.exit(DBI::dbDisconnect(db))
  DBI::dbWriteTable(db,"raw",raw)
  sql <- readLines("model.sql",encoding="UTF-8",warn=FALSE)
  sql <- paste(sql[!grepl("^ *--",sql)],collapse="\n")
  for (stmt in strsplit(sql,";",fixed=TRUE)[[1]]) {
    if (nzchar(trimws(stmt))) DBI::dbExecute(db,stmt)
  }
  query <- function(sql) DBI::dbGetQuery(db,sql)
  stable <- setdiff(fields,c("track_id","popularity","track_genre"))
  conflicts <- paste(sprintf("MIN(%s) <> MAX(%s)",stable,stable),collapse=" OR ")
  stopifnot(!nrow(query(paste("SELECT track_id FROM complete GROUP BY track_id HAVING",conflicts))))
  checks <- c(raw_rows="raw",complete_rows="complete",unique_tracks="tracks",
              genre_pairs="membership",genres="genres",multi_genre_tracks="tracks WHERE labels>1",
              conflicting_scores="tracks WHERE low_score<>high_score",
              zero_duration="tracks WHERE minutes=0",zero_scores="tracks WHERE popularity=0")
  counts <- sapply(checks,function(x) query(paste("SELECT count(*) FROM",x))[[1]])
  stopifnot(all(counts==c(114000,113999,89740,113549,114,16299,720,0,9347)))
  write.csv(data.frame(metric=names(counts),value=counts),"output/audit.csv",row.names=FALSE)
  orders <- c(genre_metrics="genre",observations="loudness,popularity",tracks="track_id",
              membership="genre,track_id",genres="genre_rank,genre",duration_summary="duration_band")
  for (name in names(orders)) {
    data <- query(paste("SELECT * FROM",name,"ORDER BY",orders[[name]]))
    write.csv(data,paste0("output/",name,".csv"),row.names=FALSE,fileEncoding="UTF-8")
  }
  features <- c("minutes","danceability","energy","loudness","speechiness",
                "acousticness","instrumentalness","liveness","valence","tempo")
  means <- paste(sprintf("avg(%s) AS %s",features,features),collapse=",")
  audio <- query(paste("SELECT genre,",means,"FROM genre_tracks GROUP BY genre ORDER BY genre"))
  write.csv(audio,"output/genre_audio.csv",row.names=FALSE)
  dest <- DBI::dbConnect(RSQLite::SQLite(),"output/spotify.sqlite")
  on.exit(DBI::dbDisconnect(dest),add=TRUE)
  RSQLite::sqliteCopyDatabase(db,dest)
}
