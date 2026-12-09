library(DBI)

con <- dbConnect(RPostgres::Postgres(), dbname = "academia")
consulta <- "SELECT nombre, nota FROM alumnos WHERE grupo = $1 ORDER BY id"
dos_a <- dbGetQuery(con, consulta, params = list("2A"))
dos_a
str(dos_a)
dbGetQuery(con, "SELECT count(*) AS alumnos FROM alumnos WHERE nota >= $1",
           params = list(7))
dbDisconnect(con)
