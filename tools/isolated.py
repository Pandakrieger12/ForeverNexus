"""Run one of the import tools with python3 -I, so that nothing beside the downloaded files is ever imported."""
from pathlib import Path
import runpy
import sys

TOOLS = {'import_data', 'import_guides'}
if len(sys.argv) < 2 or sys.argv[1] not in TOOLS:
    sys.exit('unknown tool')
here = Path(__file__).resolve().parent
sys.path.insert(0, str(here))
sys.argv = sys.argv[1:]
runpy.run_path(str(here/(sys.argv[0]+'.py')), run_name='__main__')
