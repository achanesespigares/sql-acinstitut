# Comprobaciones del capítulo 24 · SQL desde Python y R (la parte de R, con DBI y RPostgres)
library(DBI)
cat("DBI", as.character(packageVersion("DBI")), "· RPostgres", as.character(packageVersion("RPostgres")), "\n")
con <- dbConnect(RPostgres::Postgres(), dbname = "libro")
invisible(dbExecute(con, "SET log_statement = 'all'")); invisible(dbExecute(con, "SET client_min_messages = log"))
llega <- function(expr) withCallingHandlers(expr, message = function(m) {
  cat("  ", sub("\n+$", "", sub("^LOG:  ", "", conditionMessage(m))), "\n"); invokeRestart("muffleMessage") })
print(llega(dbGetQuery(con, "SHOW TimeZone")))
# ejercicio 5: los tipos que llegan a R
str(llega(dbGetQuery(con, "SELECT avg(nota) AS media, count(*) AS notas FROM notas")))
e <- llega(dbGetQuery(con, "SELECT id, inicio FROM examenes WHERE grupo = $1 AND inicio >= $2 ORDER BY inicio",
                      params = list("2A", as.Date("2027-01-01"))))
print(e); str(e)
# ejercicio 6: sin dbBegin, cada instrucción se guarda sola; con dbBegin, hasta dbCommit o dbRollback
llega({ dbBegin(con)
  print(dbExecute(con, "UPDATE notas SET nota = $1 WHERE alumno_id = $2 AND asignatura_id = $3", params = list(5, 6, 2)))
  dbRollback(con) })
print(llega(dbGetQuery(con, "SELECT nota FROM notas WHERE alumno_id = 6 AND asignatura_id = 2")))
print(llega(dbExecute(con, "UPDATE notas SET nota = $1 WHERE alumno_id = $2 AND asignatura_id = $3", params = list(5, 6, 2))))
dbDisconnect(con)
con <- dbConnect(RPostgres::Postgres(), dbname = "libro")
print(dbGetQuery(con, "SELECT nota FROM notas WHERE alumno_id = 6 AND asignatura_id = 2"))
print(dbQuoteLiteral(con, "O'Brien")); print(dbQuoteIdentifier(con, "Notas"))
dbDisconnect(con)
