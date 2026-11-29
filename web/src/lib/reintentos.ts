// La primera conexión con el servicio de visión puede tardar más de lo normal (el equipo que lo
// publica estaba inactivo). En vez de rendirse al primer intento, se reintenta tras una espera.
export async function conReintentos<T>(fn:(intento:number)=>Promise<T>,esperas:number[]=[2000,5000],dormir=(ms:number)=>new Promise(r=>setTimeout(r,ms))):Promise<T>{
 for(let intento=0;;intento++){
  try{return await fn(intento);}
  catch(e){if(intento>=esperas.length)throw e;await dormir(esperas[intento]);}
 }
}
