import sys,re,os
repo,tsv=sys.argv[1],sys.argv[2]
cache={}
for line in open(tsv):
    r,loc,fn,arg=line.rstrip('\n').split('\t')
    if r=='MEDIO-VAR':
        f,ln=loc.rsplit(':',1)
        src=cache.setdefault(f,open(os.path.join(repo,f),errors='ignore').read().split('\n'))
        m=re.match(r'\$(\w+)',arg)
        if m:
            v=m.group(1)
            # buscar la asignación más cercana hacia arriba (hasta 80 líneas)
            lo=max(0,int(ln)-80)
            ctx='\n'.join(src[lo:int(ln)-1])
            asg=re.findall(r'\$'+v+r'\s*=\s*([^;]*);',ctx)
            if asg:
                last=asg[-1]
                if re.search(r"json_decode|wso2|\['data'\]|->data\b|callApi|->get\w*\(|->model|_model->|->\w+->\w+\(|->obtener|->listar",last):
                    r='ALTO-FLUJO'
            elif re.search(r'function\s+\w+\s*\([^)]*\$'+v+r'\b',ctx):
                r='MEDIO-PARAM'
    print('\t'.join([r,loc,fn,arg]))
