# Base R. Run after the SQL import in run.R from the project directory.
d <- read.csv("output/tracks.csv", encoding="UTF-8", na.strings="", colClasses=c("character","NULL","NULL",rep("numeric",15)))
raw <- read.csv("output/observations.csv")
compare <- function(label,x,y,cut=median(x)) {
  high <- x>cut
  data.frame(sample=label,n=length(y),threshold=cut,
    gap=mean(y[high])-mean(y[!high]),slope=unname(coef(lm(y~x))[2]),r2=cor(x,y)^2)
}
s <- subset(d,low_score==high_score)
tests <- rbind(compare("Source rows",raw$loudness,raw$popularity),
 compare("Unique IDs",d$loudness,d$popularity),
 compare("Fixed source cutoff",d$loudness,d$popularity,median(raw$loudness)),
 compare("Minimum score",d$loudness,d$low_score),
 compare("Maximum score",d$loudness,d$high_score),
 compare("No conflicts",s$loudness,s$popularity))
print(tests)
write.csv(tests,"output/sensitivity.csv",row.names=FALSE)
stopifnot(nrow(d)==length(unique(d$track_id)))
g <- merge(read.csv("output/membership.csv"),d,by="track_id")
stopifnot(nrow(g)==sum(d$labels))
by_genre <- do.call(rbind,lapply(split(g,g$genre),function(a) compare(a$genre[1],a$loudness,a$popularity)))
write.csv(by_genre,"output/genre_effects.csv",row.names=FALSE)
print(table(by_genre$gap>0))

# Flat table for Power BI. Genre counts overlap; do not sum to count unique tracks.
z <- merge(read.csv("output/genres.csv"),by_genre,by.x="genre",by.y="sample")
stopifnot(all(z$tracks==z$n),all(is.finite(z$gap)),nrow(z)==length(unique(g$genre)))
z$n <- NULL
write.csv(z,"output/genre_report.csv",row.names=FALSE)

