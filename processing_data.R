library(tidyverse)
library(osdatahub)
library(sf)

key <- Sys.getenv("OS_API_KEY") #set via an environmental variable in .Renviron - this is not on github

#create output directory if it doesn't already exist
if (!dir.exists("./output")) {
  dir.create("./output")
}

#obtain information about the relevant OS data hub package
pkg <- list_os_datapackages(key = key) |>
  filter(name == "worship_community_monthly")

#this won't work on ALPHA wifi - switch to wifi connect or do it remotely
download_os_datapackages(
  product = 26420,
  version = max(pkg$versions[[1]]$id), #selects the most recent version - data updates on 1st of each month
  output_dir = "./output/",
  overwrite = TRUE,
  key = key
)

#obtain data from the downloaded zip (without unzipping)
addresses <- read_csv(
  unz("./data/add_gb_builtaddress.zip", "add_gb_builtaddress.csv")
)

#load in constituency boundaries - not on github
constituencies <- st_read("New_constituencies_OS_UK.gpkg") %>%
  subset(select = c(Code, Name)) |>
  rename("con_code" = "Code", "con_name" = "Name")

#convert addresses to geographical object, perform spatial join, return to data frame, and select columns
addresses_sf <- st_as_sf(
  addresses,
  coords = c("easting", "northing"),
  crs = 27700
) |>
  st_join(constituencies) |>
  as.data.frame() |>
  select(
    uprn,
    name,
    fulladdress,
    streetname,
    postcode,
    classificationcode,
    classificationdescription,
    longitude,
    latitude,
    con_code,
    con_name
  )

#output
write_csv(
  addresses_sf,
  paste0("./data/worship_community_data_", format(Sys.Date(), "%Y_%b"), ".csv")
)
