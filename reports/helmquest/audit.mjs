import { readFileSync, writeFileSync, readdirSync, statSync } from 'node:fs';
import { createRequire } from 'node:module';
import { pathToFileURL } from 'node:url';
import path from 'node:path';
import { createHash } from 'node:crypto';
const root = 'C:/Users/kevin/3D Simulation/capstone-main';
const require = createRequire(root + '/package.json');
const { parse, compileScript, compileTemplate } = require('@vue/compiler-sfc');
const { calculateMissionScore } = await import(pathToFileURL(root + '/helpers/missionScoring.js'));
const { evaluateTrainingStep } = await import(pathToFileURL(root + '/helpers/trainingValidation.js'));
const { loadProgress, recordMissionSession } = await import(pathToFileURL(root + '/helpers/progressStore.js'));
const cases = [
  { label: '4 steps; 140 seconds; 4/4 waypoint steps', args: { passScore:80,stepCount:4,elapsedMs:140000,waypointsReached:4,waypointSteps:4 } },
  { label: '4 steps; 600 seconds; 0/4 waypoint steps', args: { passScore:80,stepCount:4,elapsedMs:600000,waypointsReached:0,waypointSteps:4 } },
  { label: '4 steps; 70 seconds; 4/4 waypoint steps', args: { passScore:80,stepCount:4,elapsedMs:70000,waypointsReached:4,waypointSteps:4 } }
];
const oldRandom = Math.random;
Math.random = () => 0.5;
const scores = cases.map(c => ({ label:c.label, ...calculateMissionScore(c.args) }));
Math.random = oldRandom;
const context = { baseline:{boatX:0,boatZ:0,speedKnots:0,rotationDeg:0,anchorDeployed:false},startedAt:0,now:5000,stats:{speedKnots:0,rotationDeg:0},boatPosition:{x:20,z:0},waypoints:[{id:'test-zone',x:20,z:0,radius:10}],anchor:{deployed:false},activeInteraction:null };
const validation = {
  interactionStepWithoutInteraction:evaluateTrainingStep({waypointZone:'test-zone',requireInteraction:'photograph'},context),
  interactionStepWithInteraction:evaluateTrainingStep({waypointZone:'test-zone',requireInteraction:'photograph'},{...context,activeInteraction:'photograph'}),
  plainWaypointStep:evaluateTrainingStep({waypointZone:'test-zone'},context)
};
const data = new Map();
globalThis.localStorage = { getItem:k=>data.get(k)??null,setItem:(k,v)=>data.set(k,v) };
const progress = loadProgress();
const session = {studentId:'audit-student',studentName:'Synthetic audit fixture',missionId:'audit-mission',missionTitle:'Synthetic mission',moduleId:'audit-module',score:82,passScore:80,passed:true};
recordMissionSession(session,progress);
recordMissionSession({...session,score:89},progress);
const persistence = { recordCountAfterTwoAttempts:progress.sessions.filter(s=>s.studentId==='audit-student').length,latestScore:loadProgress().sessions.find(s=>s.studentId==='audit-student').score };
const source = readFileSync(root + '/App.vue','utf8');
const parsed = parse(source,{filename:'App.vue'});
const script = compileScript(parsed.descriptor,{id:'audit'});
const template = compileTemplate({source:parsed.descriptor.template.content,filename:'App.vue',id:'audit',compilerOptions:{bindingMetadata:script.bindings}});
const result = { auditDate:'2026-10-21',sourceRoot:root,scope:'Isolated helper checks and Vue compilation; no browser mission playthrough or educational evaluation',scores,validation,persistence,compilation:{parseErrors:parsed.errors,templateErrors:template.errors,scriptCompiled:Boolean(script.content)} };
const lfsPointers = [];
const files = [];
function walk(dir) {
  for (const name of readdirSync(dir)) {
    if (['node_modules','.git'].includes(name)) continue;
    const full = path.join(dir,name);
    const stat = statSync(full);
    if (stat.isDirectory()) { walk(full); continue; }
    const rel = path.relative(root,full).replaceAll('\\','/');
    files.push(rel);
    if (stat.size < 1024) {
      const txt = readFileSync(full,'utf8');
      if (txt.startsWith('version https://git-lfs.github.com/spec/v1')) lfsPointers.push(rel);
    }
  }
}
walk(root);
const evidenceFiles = ['package.json','main.js','App.vue','helpers/missionScoring.js','helpers/trainingValidation.js','helpers/progressStore.js','helpers/courseSettings.js','helpers/missionWaypoints.js','helpers/harborDocks.js','helpers/navigationTraining.js','helpers/studentMotivation.js','docs/helmquest-gantt-chart.md','docs/gantt.md','docs/database-management-system.md','docs/system-planning.md'];
result.inventory = {fileCountExcludingDependencies:files.length,lfsPointerCount:lfsPointers.length,lfsPointers};
result.sources = evidenceFiles.map(p=>({path:p,sha256:createHash('sha256').update(readFileSync(path.join(root,p))).digest('hex')}));
writeFileSync(new URL('./audit-results.json',import.meta.url),JSON.stringify(result,null,2));
console.log(JSON.stringify(result,null,2));
