# Refaz o janela.dsstore: tamanho da janela do .dmg, fundo e lugar dos dois ícones (o desenho está em janela.swift).
# Só precisa rodar se a janela mudar. Com um .dmg que já tenha o fundo montado em /Volumes/DiskGrid:
#   pip install ds_store && python3 app/janela.py /Volumes/DiskGrid app/janela.dsstore
import sys
from ds_store import DSStore
from mac_alias import Alias

volume, saida = sys.argv[1:3]
LARGURA, ALTURA, BARRA = 640, 420, 28   # BARRA = a barra de título, que conta na altura da janela
with DSStore.open(saida, 'w+') as d:
    d['.']['bwsp'] = {'ShowStatusBar': False, 'ContainerShowSidebar': False, 'ShowToolbar': False, 'ShowTabView': False,
                      'ShowPathbar': False, 'ShowSidebar': False, 'WindowBounds': '{{240, 240}, {%d, %d}}' % (LARGURA, ALTURA + BARRA)}
    d['.']['icvp'] = {'viewOptionsVersion': 1, 'backgroundType': 2, 'backgroundImageAlias': Alias.for_file(volume + '/.fundo/janela.tiff').to_bytes(),
                      'backgroundColorRed': 1.0, 'backgroundColorGreen': 1.0, 'backgroundColorBlue': 1.0,
                      'gridOffsetX': 0.0, 'gridOffsetY': 0.0, 'gridSpacing': 100.0, 'arrangeBy': 'none', 'showIconPreview': False,
                      'showItemInfo': False, 'labelOnBottom': True, 'textSize': 13.0, 'iconSize': 128.0,
                      'scrollPositionX': 0.0, 'scrollPositionY': 0.0}
    d['.']['vSrn'] = ('long', 1)
    d['DiskGrid.app']['Iloc'] = (167, 112)
    d['Applications']['Iloc'] = (473, 112)
