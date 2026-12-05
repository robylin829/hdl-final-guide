import createPreprocessor from './vendor/icarus/ivlpp.js';
import createCompiler from './vendor/icarus/ivl.js';
import createRuntime from './vendor/icarus/vvp.js';

const configuration = [
  'basedir:/',
  'module:system.vpi',
  'sys_func:/system.sft',
  'generation:2012',
  'generation:no-specify',
  'root:tb',
  'out:/design.vvp',
  'iwidth:32',
  'widthcap:65536',
  'functor:cprop',
  'functor:nodangle',
  'flag:DLL=vvp.tgt',
  '',
].join('\n');

function lineBuffer(limit = 18000) {
  let output = '';
  let truncated = false;
  return {
    write(line) {
      if (output.length < limit) {
        output += line.slice(0, limit - output.length) + '\n';
      } else {
        truncated = true;
      }
    },
    text: () => output.trimEnd() + (truncated ? '\n…' : ''),
  };
}

export async function runSimulation({ source, testbench, support, passLine, sourceName = 'starter.sv', keyboardSource }, progress = () => {}) {
  const diagnostics = lineBuffer();
  progress('compiling');
  const preprocessed = [];
  const preprocessor = await createPreprocessor({
    print: (line) => preprocessed.push(line),
    printErr: diagnostics.write,
  });
  const files = [['io.sv', support], [sourceName, source], ['tb.sv', testbench]];
  if (keyboardSource) files.push(['keyboard.sv', keyboardSource]);
  for (const [name, text] of files) preprocessor.FS.writeFile('/' + name, text + '\n');
  preprocessor.FS.writeFile('/defines.svh', '`define __ICARUS__ 1\n');
  const preprocessStatus = preprocessor.callMain(['-L', '/defines.svh', ...files.map(([name]) => '/' + name)]);
  if (preprocessStatus !== 0) {
    return { kind: 'compile-error', log: diagnostics.text() };
  }

  const compiler = await createCompiler({
    print: diagnostics.write,
    printErr(line) {
      // The port links system.vpi into vvp instead of loading it into ivl.
      if (line !== "error: Failed to open 'system.vpi' because:"
          && !line.includes('dynamic linking not enabled')) diagnostics.write(line);
    },
  });
  compiler.FS.writeFile('/ivl.conf', configuration);
  compiler.FS.writeFile('/system.sft', '$sformatf vpiSysFuncString\n');
  compiler.FS.writeFile('/input.sv', preprocessed.join('\n') + '\n');
  const compileStatus = compiler.callMain(['-C/ivl.conf', '--', '/input.sv']);
  if (compileStatus !== 0 || !compiler.FS.analyzePath('/design.vvp').exists) {
    return { kind: 'compile-error', log: diagnostics.text() };
  }

  progress('simulating');
  let passed = false;
  let failure = '';
  const log = lineBuffer();
  function record(line) {
    const fatal = line.match(/^FATAL:\s+.*?:\d+:\s*(.+)$/i);
    if (fatal && !failure) failure = fatal[1];
    if (line.trim() === passLine) passed = true;
    log.write(line);
  }
  const runtime = await createRuntime({ print: record, printErr: record });
  runtime.FS.writeFile('/design.vvp', compiler.FS.readFile('/design.vvp'));
  const exitStatus = runtime.callMain(['-n', '/design.vvp']);
  const details = [diagnostics.text(), log.text()].filter(Boolean).join('\n');
  if (exitStatus === 0 && passed && !failure) return { kind: 'passed', log: details };
  return { kind: failure ? 'failed' : 'incomplete', failure, log: details };
}
