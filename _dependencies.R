# Packages the lockfile must have and renv may not find in the code: the render
# uses ragg and rmarkdown, and every lesson may use the others.
library(dplyr)
library(ggplot2)
library(ragg)
library(rmarkdown)
library(scales)
library(tidyr)
