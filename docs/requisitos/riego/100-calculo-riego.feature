# language: es
# Issue: #23
@REQ-100 @riego @dominio @milestone-M4
Característica: Cálculo de cuánto y cuándo regar cada planta
  Como dueño de plantas
  Quiero que la app calcule cuántos mililitros y cada cuántos días regar cada planta
  Para darle el agua justa según su especie, la estancia, la estación y el tiempo

  Escenario: Cada especie tiene su propio ritmo y cantidad base de riego
    Dado que tengo una "Monstera deliciosa" y un "Cactus" en la misma estancia interior con luz media
    Y que es primavera con un clima templado
    Cuando se calcula el plan de riego de ambas plantas
    Entonces la "Monstera deliciosa" necesita regarse más a menudo y con más mililitros que el "Cactus"

  Escenario: Más luz o estar en exterior acelera la necesidad de riego
    Dado que tengo dos "Romero" iguales en la misma época del año
    Y uno está en "Salón" (interior, luz media) y el otro en "Terraza" (exterior, sol directo)
    Cuando se calcula el plan de riego de ambos
    Entonces el de "Terraza" se riega con más frecuencia y mayor cantidad de agua que el de "Salón"

  Escenario: La calefacción o el aire acondicionado resecan el ambiente interior
    Dado que tengo una "Monstera deliciosa" en el "Salón" (interior)
    Cuando la estancia tiene calefacción en invierno o aire acondicionado en verano
    Entonces el intervalo entre riegos es más corto que en una estancia igual sin climatización

  Escenario: Una evapotranspiración alta en verano aumenta el riego
    Dado que tengo una planta en "Terraza" (exterior) en verano
    Y que la previsión marca una evapotranspiración (ET₀) alta
    Cuando se calcula el próximo riego
    Entonces el intervalo entre riegos se acorta y los mililitros recomendados aumentan

  Escenario: Una evapotranspiración baja en invierno reduce el riego
    Dado que tengo una planta en "Terraza" (exterior) en invierno
    Y que la previsión marca una evapotranspiración (ET₀) baja
    Cuando se calcula el próximo riego
    Entonces el intervalo entre riegos se alarga y los mililitros recomendados disminuyen

  Escenario: Al registrar un riego se calcula la siguiente fecha desde hoy
    Dado que mi planta "Moni" tenía riego previsto para hoy con frecuencia de cada 7 días
    Cuando registro que la he regado hoy
    Entonces su próximo riego queda programado para dentro de 7 días
