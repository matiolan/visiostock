import {test} from 'node:test';
import assert from 'node:assert/strict';
import {conReintentos} from '../src/lib/reintentos.ts';
const sinEspera=async()=>{};
test('devuelve el resultado del primer intento que funciona',async()=>{
 const intentos=[];const r=await conReintentos(async i=>{intentos.push(i);if(i<2)throw new Error('lento');return 'listo';},[1,1],sinEspera);
 assert.equal(r,'listo');assert.deepEqual(intentos,[0,1,2]);});
test('no reintenta si el primer intento funciona',async()=>{let n=0;assert.equal(await conReintentos(async()=>{n++;return 7;},[1,1],sinEspera),7);assert.equal(n,1);});
test('se rinde tras agotar las esperas con el último error',async()=>{
 let n=0;await assert.rejects(conReintentos(async()=>{n++;throw new Error('caído '+n);},[1,1],sinEspera),/caído 3/);assert.equal(n,3);});
test('espera lo indicado entre intentos',async()=>{
 const esperas=[];await conReintentos(async i=>{if(i<2)throw new Error('x');return 1;},[2000,5000],async ms=>{esperas.push(ms);});assert.deepEqual(esperas,[2000,5000]);});
