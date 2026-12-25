// Übersetzt die reinen Luau-Module in JavaScript, damit die Vorschau denselben Spielcode ausführt.
// Unterstützt die in diesem Projekt benutzte Teilmenge und bricht bei allem anderen ab.
import { execFileSync } from "node:child_process";

const reserved = new Set("break case catch class const continue debugger default delete do else enum export extends false finally for function if import in instanceof new null return super switch this throw true try typeof var void while with yield let static await arguments eval".split(" "));

export function translate(file, astTool) {
  const ast = JSON.parse(execFileSync(astTool, [file], { maxBuffer: 1 << 28 }).toString());
  const names = new Map();
  let n = 0;
  const local = (l) => {
    const key = l.name + "@" + l.location;
    if (!names.has(key)) names.set(key, (reserved.has(l.name) ? "_" : "") + l.name + "$" + n++);
    return names.get(key);
  };
  const fail = (node) => { throw new Error(`${file} ${node.location}: ${node.type} wird nicht unterstützt`); };
  const multi = (e) => e.type === "AstExprCall" || e.type === "AstExprVarargs";
  const str = JSON.stringify;
  const list = (es) => es.map((e, i) => (i === es.length - 1 && multi(e) ? "..." + raw(e) : one(e))).join(",");
  // raw: Array aller Werte, one: genau ein Wert
  function raw(e) {
    if (e.type === "AstExprVarargs") return "$va";
    if (e.self) return `R.method(${one(e.func.expr)},${str(e.func.index)}${e.args.length ? "," + list(e.args) : ""})`;
    return `R.call(${one(e.func)}${e.args.length ? "," + list(e.args) : ""})`;
  }
  function fn(f) {
    const a = f.args.map(local);
    if (f.self) a.unshift(local(f.self));
    if (f.vararg) a.push("...$va");
    return `(${a.join(",")})=>{${block(f.body)}return []}`;
  }
  const cond = (e) => (boolish(e) ? one(e) : `R.t(${one(e)})`);
  const boolish = (e) => (e.type === "AstExprBinary" && e.op.startsWith("Compare")) || (e.type === "AstExprUnary" && e.op === "Not") || e.type === "AstExprConstantBool" || (e.type === "AstExprGroup" && boolish(e.expr)) || (e.type === "AstExprBinary" && /And|Or/.test(e.op) && boolish(e.left) && boolish(e.right));
  const ops = { Add: "+", Sub: "-", Mul: "*", Div: "/", CompareLt: "<", CompareLe: "<=", CompareGt: ">", CompareGe: ">=", CompareEq: "===", CompareNe: "!==" };
  function bin(op, l, r, le, re) {
    if (ops[op]) return `(${l}${ops[op]}${r})`;
    if (op === "Mod") return `R.mod(${l},${r})`;
    if (op === "Pow") return `Math.pow(${l},${r})`;
    if (op === "FloorDiv") return `Math.floor(${l}/${r})`;
    if (op === "Concat") return `(R.str(${l})+R.str(${r}))`;
    throw new Error("Operator " + op);
  }
  function one(e) {
    switch (e.type) {
      case "AstExprGroup": return one(e.expr);
      case "AstExprLocal": return local(e.local);
      case "AstExprGlobal": return `G.${e.global}`;
      case "AstExprConstantNumber": return e.value === null || e.value === "Infinity" ? "Infinity" : `${e.value}`;
      case "AstExprConstantString": return str(e.value);
      case "AstExprConstantBool": return `${e.value}`;
      case "AstExprConstantNil": return "undefined";
      case "AstExprTypeAssertion": return one(e.expr);
      case "AstExprVarargs": return "$va[0]";
      case "AstExprCall": return `${raw(e)}[0]`;
      case "AstExprFunction": return `(${fn(e)})`;
      case "AstExprIndexName": return `R.get(${one(e.expr)},${str(e.index)})`;
      case "AstExprIndexExpr": return `R.get(${one(e.expr)},${one(e.index)})`;
      case "AstExprIfElse": return `(${cond(e.condition)}?${one(e.trueExpr)}:${one(e.falseExpr)})`;
      case "AstExprUnary":
        if (e.op === "Not") return `!${cond(e.expr)}`;
        if (e.op === "Minus") return `(-${one(e.expr)})`;
        return `R.len(${one(e.expr)})`;
      case "AstExprBinary":
        if (e.op === "And" || e.op === "Or") {
          if (boolish(e)) return `(${one(e.left)}${e.op === "And" ? "&&" : "||"}${one(e.right)})`;
          return `R.${e.op === "And" ? "and" : "or"}(${one(e.left)},()=>${one(e.right)})`;
        }
        return bin(e.op, one(e.left), one(e.right));
      case "AstExprTable": {
        const arr = [], hash = [];
        for (const it of e.items) it.kind === "item" ? arr.push(it.value) : hash.push(`[${one(it.key)},${one(it.value)}]`);
        return `R.table([${list(arr)}],[${hash.join(",")}])`;
      }
      case "AstExprInterpString": return "(" + e.strings.map((s, i) => str(s) + (e.expressions[i] ? `+R.str(${one(e.expressions[i])})` : "")).join("+") + ")";
      default: return fail(e);
    }
  }
  function assign(v, value) {
    if (v.type === "AstExprLocal") return `${local(v.local)}=${value};`;
    if (v.type === "AstExprIndexName") return `R.set(${one(v.expr)},${str(v.index)},${value});`;
    if (v.type === "AstExprIndexExpr") return `R.set(${one(v.expr)},${one(v.index)},${value});`;
    return fail(v);
  }
  const block = (b) => b.body.map(stat).join("\n");
  function stat(s) {
    switch (s.type) {
      case "AstStatBlock": return `{${block(s)}}`;
      case "AstStatTypeAlias": case "AstStatTypeFunction": return "";
      case "AstStatExpr": return raw(s.expr) + ";";
      case "AstStatBreak": return "break;";
      case "AstStatContinue": return "continue;";
      case "AstStatReturn":
        if (s.list.length === 1 && s.list[0].type === "AstExprCall") return `return ${raw(s.list[0])};`;
        return `return [${list(s.list)}];`;
      case "AstStatLocal": {
        if (s.vars.length === 1 && s.values.length <= 1) return `let ${local(s.vars[0])}${s.values.length ? "=" + one(s.values[0]) : ""};`;
        const v = list(s.values);
        return `let [${s.vars.map(local).join(",")}]=[${v}];`;
      }
      case "AstStatLocalFunction": return `const ${local(s.name)}=${fn(s.func)};`;
      case "AstStatFunction": return assign(s.name, fn(s.func));
      case "AstStatAssign":
        if (s.vars.length === 1) return assign(s.vars[0], one(s.values[0]));
        return `{const $v=[${list(s.values)}];${s.vars.map((v, i) => assign(v, `$v[${i}]`)).join("")}}`;
      case "AstStatCompoundAssign": return assign(s.var, bin(s.op, one(s.var), one(s.value)));
      case "AstStatIf": {
        let out = `if(${cond(s.condition)}){${block(s.thenbody)}}`;
        if (s.elsebody) out += `else ${s.elsebody.type === "AstStatIf" ? stat(s.elsebody) : `{${block(s.elsebody)}}`}`;
        return out;
      }
      case "AstStatWhile": return `while(${cond(s.condition)}){${block(s.body)}}`;
      case "AstStatRepeat": return `do{${block(s.body)}}while(!${cond(s.condition)});`;
      case "AstStatFor": {
        const v = local(s.var), step = s.step ? one(s.step) : "1";
        return `for(let $i${n}=${one(s.from)},$e${n}=${one(s.to)},$s${n}=${step};$s${n}>0?$i${n}<=$e${n}:$i${n}>=$e${n};$i${n}+=$s${n}){let ${v}=$i${n};${((n++), block(s.body))}}`;
      }
      case "AstStatForIn": return `for(let [${s.vars.map(local).join(",")}] of R.iter(${list(s.values)})){${block(s.body)}}`;
      default: return fail(s);
    }
  }
  return `(G,R)=>{${block(ast.root)}}`;
}
