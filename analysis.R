# Final project
# ALY6010: Probability Theory and Introductory Statistics
# Yifei Huang

        
         
cat("\014")

library(tidyverse)
library(janitor)
library(dplyr)

df_raw <- read_csv("spotify-tracks-dataset.csv", show_col_types = FALSE) %>%
  clean_names()

# Missing value check
na_total <- sum(is.na(df_raw))
na_by_col <- sort(colSums(is.na(df_raw)), decreasing = TRUE)
na_by_col[na_by_col > 0]

# Remove missing values
df <- na.omit(df_raw)
dim(df_raw)
dim(df)

# Basic range checks
summary(df$popularity)
range(df$popularity, na.rm = TRUE)

# Check variables that should fall between 0 and 1
cols_01 <- intersect(c("danceability","energy","acousticness","valence"), names(df))
summary(df[cols_01])

# Summary statistics for key variables used in the analysis
key_vars <- df[, c("popularity","danceability","energy","valence","loudness")]
summary(key_vars)

# Histogram of popularity distribution
df_nozero <- df[df$popularity > 0, ]

png("spotify1.png", width=800, height=300)

ggplot(df_nozero, aes(x = popularity)) +
  geom_histogram(binwidth = 5, fill = "steelblue", color = "black") +
  labs(
    title = "Distribution of Song Popularity",
    x = "Popularity",
    y = "Frequency"
  ) +
  theme_minimal()

dev.off()

# Scatterplot of loudness vs popularity
png("spotify2.png", width=800, height=300)
ggplot(df, aes(x = loudness, y = popularity)) +
  geom_point(alpha = 0.1) +
  geom_smooth(method = "lm", color = "red", se = FALSE) +
  labs(
    title = "Popularity vs Loudness with Regression Line",
    x = "Loudness",
    y = "Popularity"
  ) +
  theme_minimal()
dev.off()

# Calculate 25th and 75th percentiles of popularity
q25 <- quantile(df$popularity, 0.25)
q75 <- quantile(df$popularity, 0.75)

# Create popularity groups: High, Low, and Middle
df_subset <- df %>%
  mutate(
    popularity_group = case_when(
      popularity <= q25 ~ "Low",
      popularity >= q75 ~ "High",
      TRUE ~ "Middle"
    )
  )

# Keep only High and Low groups for comparison
df_subset <- df_subset %>%
  filter(popularity_group != "Middle")

df_subset %>%
  group_by(popularity_group) %>%
  summarise(
    mean_loudness = mean(loudness),
    mean_energy = mean(energy),
    mean_danceability = mean(danceability)
  )


df_loud <- df %>%
  mutate(
    loud_group = ifelse(loudness > median(loudness), "Louder", "Quieter")
  )

df_loud %>%
  group_by(loud_group) %>%
  summarise(
    mean_popularity = mean(popularity),
    mean_energy = mean(energy),
    mean_danceability = mean(danceability)
  )

# Boxplot: popularity distribution by loudness group
png("spotify3.png", width=800, height=300)
ggplot(df_loud, aes(x = loud_group, y = popularity)) +
  geom_boxplot(fill = "skyblue") +
  labs(
    title = "Popularity by Loudness Group",
    x = "Loudness Group",
    y = "Popularity"
  ) +
  theme_minimal()
dev.off()

# Boxplot: energy distribution by loudness group
png("spotify4.png", width=800, height=300)
ggplot(df_loud, aes(x = loud_group, y = energy)) +
  geom_boxplot(fill = "lightgreen") +
  labs(
    title = "Energy by Loudness Group",
    x = "Loudness Group",
    y = "Energy"
  ) +
  theme_minimal()
dev.off()


df_subset <- df %>%
  mutate(
    popularity_group = case_when(
      popularity <= q25 ~ "Low",
      popularity >= q75 ~ "High",
      TRUE ~ "Middle"
    )
  )

df_subset <- df_subset %>%
  filter(popularity_group != "Middle")

png("spotify5.png", width = 800, height = 300)

ggplot(df_subset, aes(x = popularity_group, y = loudness)) +
  geom_boxplot(fill = "lightblue") +
  labs(
    title = "Loudness by Popularity Group",
    x = "Popularity Group",
    y = "Loudness"
  ) +
  theme_minimal()

dev.off()


t.test(loudness ~ popularity_group, data = df_subset)

# View basic structure
str(df_raw)
dim(df_raw)
names(df_raw)

# Check missing values
sum(is.na(df_raw))
colSums(is.na(df_raw))

# Remove missing values
df <- na.omit(df_raw)

# Check dimensions after cleaning
dim(df)

median_loudness <- median(df$loudness, na.rm = TRUE)

df$loud_group <- ifelse(df$loudness >= median_loudness, "Louder", "Quieter")
df$loud_group <- as.factor(df$loud_group)

# Check group sizes
table(df$loud_group)

# Check mean popularity by group
aggregate(popularity ~ loud_group, data = df, mean)

# One-sample t-test for popularity
t_test_one <- t.test(df$popularity, mu = 35)
t_test_one

# Two-sample t-test (Louder vs Quieter)
t_test_two <- t.test(popularity ~ loud_group, data = df)
t_test_two

# Correlation with popularity
cor(df$popularity, df$instrumentalness, use = "complete.obs")

# Optional: simple group comparison 
median_instr <- median(df$instrumentalness, na.rm = TRUE)

df$instr_group <- ifelse(df$instrumentalness >= median_instr, "High", "Low")
df$instr_group <- as.factor(df$instr_group)

aggregate(popularity ~ instr_group, data = df, mean)

model <- lm(popularity ~ loudness, data = df)
summary(model)
