# The browser receives summary tables only. This step can run without the raw CSV.
tables <- c("genre_metrics","genre_audio","features","correlations","importance",
            "models","folds","audit","sensitivity","overlap","zero_check")
summary_data <- lapply(setNames(tables,tables),function(name) {
  x <- read.csv(paste0("output/",name,".csv"),encoding="UTF-8",check.names=FALSE)
  stopifnot(!anyNA(x), !any(c("track_id","artists","track_name") %in% names(x)))
  x
})
with(summary_data, {
  stopifnot(nrow(genre_metrics)==114, identical(genre_metrics$genre,genre_audio$genre),
            nrow(features)==30, nrow(correlations)==11, nrow(folds)==20,
            sum(folds$test[folds$model=="Tree ensemble"])==89740,
            nrow(models)==4, nrow(importance)==10, nrow(sensitivity)==6)
})
data_json <- jsonlite::toJSON(summary_data,digits=NA,rownames=FALSE)
data_json <- gsub("<","\\u003c",data_json,fixed=TRUE)
page <- readLines("template.html",encoding="UTF-8",warn=FALSE)
stopifnot(sum(grepl("/*DATA*/",page,fixed=TRUE))==1)
page <- sub("/*DATA*/",data_json,page,fixed=TRUE)
writeLines(enc2utf8(page),"Spotify_Explorer.html",useBytes=TRUE)
