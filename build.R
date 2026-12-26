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
  stable <- setdiff(fields,c("track_id","popularity","track_genre"))
  conflicts <- paste(sprintf("MIN(%s) <> MAX(%s)",stable,stable),collapse=" OR ")
  checks <- c(raw_rows="raw",complete_rows="complete",unique_tracks="tracks",
              genre_pairs="membership",genres="genres",multi_genre_tracks="tracks WHERE labels>1",
              conflicting_scores="tracks WHERE low_score<>high_score",
              zero_duration="tracks WHERE minutes=0",zero_scores="tracks WHERE popularity=0")
  orders <- c(genre_metrics="genre",observations="loudness,popularity",tracks="track_id",
              membership="genre,track_id",genres="genre_rank,genre",duration_summary="duration_band",
              overlap="first_label,second_label")
  features <- c("minutes","danceability","energy","loudness","speechiness",
                "acousticness","instrumentalness","liveness","valence","tempo")
  means <- paste(sprintf("avg(%s) AS %s",features,features),collapse=",")
  queries <- list(
    conflicts=paste("SELECT track_id FROM complete GROUP BY track_id HAVING",conflicts),
    audit=paste(sprintf("SELECT '%s' AS metric, COUNT(*) AS value FROM %s",names(checks),checks),
                collapse=" UNION ALL "),
    genre_audio=paste("SELECT genre,",means,"FROM genre_tracks GROUP BY genre ORDER BY genre"))
  for (name in names(orders)) {
    queries[[name]] <- paste("SELECT * FROM",name,"ORDER BY",orders[[name]])
  }

  # Both adapters run exactly the same SQL. Only one is required.
  if (requireNamespace("RSQLite", quietly=TRUE)) {
    db <- DBI::dbConnect(RSQLite::SQLite(),":memory:")
    on.exit(DBI::dbDisconnect(db))
    DBI::dbWriteTable(db,"raw",raw,row.names=FALSE)
    sql <- readLines("model.sql",encoding="UTF-8",warn=FALSE)
    sql <- paste(sql[!grepl("^ *--",sql)],collapse="\n")
    for (stmt in strsplit(sql,";",fixed=TRUE)[[1]]) {
      if (nzchar(trimws(stmt))) DBI::dbExecute(db,stmt)
    }
    result <- lapply(queries,function(q) DBI::dbGetQuery(db,q))
    dest <- DBI::dbConnect(RSQLite::SQLite(),"output/spotify.sqlite")
    on.exit(DBI::dbDisconnect(dest),add=TRUE)
    RSQLite::sqliteCopyDatabase(db,dest)
  } else {
    if (!nzchar(Sys.which("node"))) stop("Install RSQLite or Node.js 24.")
    message("Using SQLite via Node.js")
    tmp <- tempfile()
    dir.create(tmp)
    on.exit(unlink(tmp,recursive=TRUE))
    jsonlite::write_json(raw,file.path(tmp,"rows.json"),digits=NA)
    jsonlite::write_json(queries,file.path(tmp,"queries.json"),auto_unbox=TRUE)
    stopifnot(system2("node",c("tools/sqlite.cjs",shQuote(tmp)))==0)
    result <- lapply(setNames(names(queries),names(queries)),function(name)
      jsonlite::read_json(file.path(tmp,paste0(name,".json")),simplifyVector=TRUE))
  }
  stopifnot(NROW(result$conflicts)==0,
            all(result$audit$value==c(114000,113999,89740,113549,114,16299,720,0,9347)))
  result$conflicts <- NULL
  for (name in names(result)) {
    write.csv(result[[name]],paste0("output/",name,".csv"),row.names=FALSE,fileEncoding="UTF-8")
  }
}
