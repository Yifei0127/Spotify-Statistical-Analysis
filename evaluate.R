# Fixed specifications, no hyperparameter search on held-out results.
library(rpart)
d <- read.csv("output/design.csv")
features <- names(d)[1:10]
y <- d$popularity
pred <- matrix(NA_real_,nrow(d),4,dimnames=list(NULL,c("Training mean","Loudness only","Linear / 10","Tree ensemble")))
set.seed(42)
folds <- list()
importance <- matrix(0,5,10,dimnames=list(NULL,features))
for (i in 0:4) {
    train <- d[[paste0("train",i)]]==1
    test <- d$fold==i
    stopifnot(!any(train & test))
    tr <- d[train,c(features,"popularity")]
    te <- d[test,features]
    pred[test,1] <- mean(tr$popularity)
    pred[test,2] <- predict(lm(popularity~loudness,tr),te)
    pred[test,3] <- predict(lm(popularity~.,tr),te)
    # Bootstrap rows and sample 7 predictors per tree, not per node.
    trees <- lapply(1:40,function(j) {
        sub <- tr[sample.int(nrow(tr),replace=TRUE),c(sample(features,7),"popularity")]
        rpart(popularity~.,data=sub,method="anova",
              control=rpart.control(cp=0.0002,minbucket=40,maxdepth=10,xval=0))
    })
    score <- function(z) rowMeans(vapply(trees,function(m) predict(m,z),numeric(nrow(z))))
    pred[test,4] <- score(te)
    mae <- colMeans(abs(pred[test,]-y[test]))
    for (k in features) {
        shuffled <- te
        shuffled[[k]] <- sample(te[[k]])
        importance[i+1,k] <- mean(abs(score(shuffled)-y[test]))-mae[4]
    }
    folds[[i+1]] <- data.frame(fold=i+1,train=sum(train),test=sum(test),model=colnames(pred),mae=mae)
    print(folds[[i+1]])
}
stopifnot(all(is.finite(pred)))
err <- pred-y
metrics <- data.frame(model=colnames(pred),mae=colMeans(abs(err)),rmse=sqrt(colMeans(err^2)),r2=1-colSums(err^2)/sum((y-mean(y))^2))
print(metrics)
write.csv(metrics,"output/models.csv",row.names=FALSE)
write.csv(do.call(rbind,folds),"output/folds.csv",row.names=FALSE)
write.csv(data.frame(feature=features,delta_mae=colMeans(importance)),"output/importance.csv",row.names=FALSE)

