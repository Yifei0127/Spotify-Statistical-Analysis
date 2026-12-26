# Recalculate both rankings with and without zeros, keeping ID weights unchanged.
scores <- read.csv("output/tracks.csv",colClasses=c("character",rep("NULL",2),"numeric",rep("NULL",14)))
pairs <- read.csv("output/membership.csv")
v <- scores$popularity[match(pairs$track_id,scores$track_id)]
by_label <- split(v,pairs$genre)
stopifnot(!anyNA(v),length(by_label)==114)
top <- function(x) names(x)[order(-x,names(x),method="radix")[1:10]]
audit_ranks <- function(keep,k) {
  sets <- if (keep) by_label else lapply(by_label,function(x) x[x>0])
  avg <- sapply(sets,mean)
  share <- sapply(sets,function(x) mean(x>=k))
  data.frame(cut=k,zeros=if(keep) "Retained" else "Excluded",
             ids=sum(keep | scores$popularity>0),leader=top(share)[1],
             pop=share["pop"],dance=share["dance"],
             shared=length(intersect(top(avg),top(share))))
}
audit <- do.call(rbind,lapply(c(60,70,80),function(k)
  rbind(audit_ranks(TRUE,k),audit_ranks(FALSE,k))))
stopifnot(all(audit$shared[audit$cut==70]==c(2,5)))
write.csv(audit,"output/zero_check.csv",row.names=FALSE)

# Independently check the SQL intersections using track ID sets.
ov <- read.csv("output/overlap.csv")
for(k in c(60,70,80)) {
  ids <- split(pairs$track_id[v>=k],pairs$genre[v>=k])
  mat <- matrix(0,length(by_label),length(by_label),dimnames=list(names(by_label),names(by_label)))
  mat[cbind(match(ov$first_label,rownames(mat)),match(ov$second_label,colnames(mat)))] <- ov[[paste0("n",k)]]
  mat[lower.tri(mat)] <- t(mat)[lower.tri(mat)]
  for(label in names(by_label)) {
    counts <- vapply(rownames(mat),function(y) length(intersect(ids[[label]],ids[[y]])),integer(1))
    stopifnot(all(counts==mat[label,]))
  }
  if(k==70) stopifnot(mat["pop","pop-film"]==67,mat["pop-film","pop-film"]==67,
                      mat["electro","electro"]-mat["pop","electro"]==221)
}
