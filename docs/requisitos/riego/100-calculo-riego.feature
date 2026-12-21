# language: es
# Issue: #23
@REQ-100 @riego @dominio @milestone-M4
Característica: Cálculo de cuánto y cuándo regar cada planta
  Como dueño de plantas
  Quiero que la app calcule cuántos mililitros y cada cuántos días regar cada planta
  Para darle el agua justa según su especie, la luz calculada, el clima real y la proximidad a calefacción o aire

  Escenario: Cada especie tiene su propio ritmo y cantidad base de riego
    Dado que tengo una "Monstera deliciosa" y un "Cactus" en la misma estancia interior
    Y que es primavera con un clima templado
    Cuando se calcula el plan de riego de ambas plantas
    Entonces la "Monstera deliciosa" necesita regarse más a menudo y con más mililitros que el "Cactus"

  Escenario: Estar en exterior y con mayor luz calculada acelera la necesidad de riego
    Dado que tengo dos "Romero" iguales en la misma época del año
    Y uno está en "Salón" (interior, calle o edificios enfrente) y el otro en "Terraza" (exterior, despejada)
    Cuando se calcula el plan de riego de ambos
    Entonces el de "Terraza" se riega con más frecuencia y mayor cantidad de agua que el de "Salón"

  Escenario: La calefacción y el aire acondicionado solo afectan cuando realmente se encienden
    Dado que tengo una "Monstera deliciosa" en el "Salón" (interior, con calefacción y aire acondicionado)
    Cuando la temperatura máxima exterior es templada (20 °C)
    Entonces ni la calefacción ni el aire acortan el intervalo de riego
    Y cuando la máxima exterior baja de 16 °C se activa la calefacción y el intervalo se acorta
    Y cuando la máxima exterior supera los 27 °C se activa el aire acondicionado y el intervalo se acorta

  Escenario: La temperatura objetivo y estar junto a la fuente resecan más el sustrato
    Dado que la calefacción está activa por frío exterior (< 16 °C)
    Cuando comparo una planta alejada a 20 °C frente a una planta junto a calefacción a 24 °C
    Entonces la planta junto a calefacción a 24 °C necesita regarse con más frecuencia

  Escenario: La humedad exterior del tiempo ajusta el riego de plantas de exterior
    Dado que tengo un "Romero" en "Terraza" (exterior)
    Cuando la humedad relativa exterior es muy baja (< 35 %) frente a muy alta (> 80 %)
    Entonces con humedad baja el intervalo de riego es más corto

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
