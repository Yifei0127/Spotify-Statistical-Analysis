# One row per track, in the order produced by SQL.
library(stringi)
d <- read.csv("output/tracks.csv", encoding="UTF-8", na.strings=NULL)
features <- c("minutes","danceability","energy","loudness","speechiness",
              "acousticness","instrumentalness","liveness","valence","tempo")
x <- d[c(features, "popularity")]
stopifnot(all(is.finite(as.matrix(x))))
write.csv(data.frame(feature=names(x), cor(x)), "output/correlations.csv", row.names=FALSE)

# Standardize each group difference by the full sample's standard deviation.
groups <- lapply(c(60,70,80), function(k) {
  high <- x$popularity >= k
  above <- colMeans(x[high, features])
  below <- colMeans(x[!high, features])
  data.frame(feature=features, threshold=k, above_n=sum(high), below_n=sum(!high),
             above, below, std_gap=(above-below)/sapply(x[features], sd))
})
write.csv(do.call(rbind, groups), "output/features.csv", row.names=FALSE)

# Freeze the original five-way split across runtimes. One digit per sorted lead name.
credits <- stri_split_fixed(d$artists, ";")
artist <- stri_trans_casefold(stri_trim_both(unlist(credits)))
track <- rep(seq_len(nrow(x)), lengths(credits))
lead <- artist[!duplicated(track)]
ids <- sort(unique(lead), method="radix")
fold <- as.integer(strsplit(readLines("split.txt"), "")[[1]])
stopifnot(length(fold)==length(ids), all(fold %in% 0:4))
x$fold <- fold[match(lead,ids)]
for (i in 0:4) {
  test <- x$fold==i
  held <- unique(artist[test[track]])
  # Exclude collaborations with any test artist, including secondary credits.
  excluded <- unique(track[artist %in% held])
  train <- !seq_len(nrow(x)) %in% excluded
  stopifnot(!any(train & test), !any(artist[train[track]] %in% held))
  x[[paste0("train",i)]] <- as.integer(train)
}
stopifnot(all(tabulate(x$fold+1)==c(18311,18224,17108,17827,18270)))
write.csv(x,"output/design.csv",row.names=FALSE)
