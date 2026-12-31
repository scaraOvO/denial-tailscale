from PySide6.QtGui import QImage,QPainter
from PySide6.QtSvg import QSvgRenderer
from pathlib import Path
for path in [Path('dentail.svg'),*Path('icons').glob('[a-z]*.svg')]:
    size=256 if path.stem=='dentail' else 88
    for theme,color in [('dark','#eeedf5'),('light','#252331')]:
        img=QImage(size,size,QImage.Format_ARGB32_Premultiplied)
        img.fill(0)
        svg=QSvgRenderer(path.read_bytes().replace(b'#dfdfed',color.encode()))
        assert svg.isValid()
        p=QPainter(img);svg.render(p);p.end()
        dest=path.with_suffix('.png') if size==256 else path.with_name(theme+'-'+path.stem+'.png')
        assert img.save(str(dest))
