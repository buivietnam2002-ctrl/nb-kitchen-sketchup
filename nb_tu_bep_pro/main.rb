# ==============================================================================
# NB TU BEP PRO V47.0 - PURE RUBY PARAMETRIC ENGINE (SIEU MUOT, KHONG LAG!)
# - Bo han co che Dynamic Component 350 khoi an gay lag & loi khong doi lenx/leny/lenz.
# - Dung hinh truc tiep bang Ruby (< 0.05 giay moi lan cap nhat!), chi dung dung
#   cac chi tiet dang bat, moi chi tiet la 1 khoi ran sach se (khong duong ghep thua):
#   + 2 Tam hoi: 1 tam lien khoi duy nhat co san vet khau goc tren & khau ngan keo.
#   + Khung nhom: 4 thanh cat vat 45 do lien mach + khoet chen ban le 3D that (12mm)
#     truc tiep tren thanh nhom dung (CK53: 35mm + 2 vit 45mm; CK20: 15mm + 2 vit 36mm).
#   + Tam_Kinh: 1 khoi kinh vat 2mm deu 4 canh doc lap dan am 2mm duoi vien khung,
#     loi truoc vien 2-3mm (kinh 4mm -> loi 2mm, kinh 5mm -> loi 3mm).
#   + Tay nam am C (22x20x2mm) & Tay nam am J (22x20x2mm): tu thut khung & kinh 22mm,
#     chay xuyen suot 100%, tu dong chieu theo He tu (Duoi/Treo/Dung).
#   + Ho tro dong bo 2 chieu voi cong cu Scale (S): keo Scale xong tu dong tinh lai
#     kich thuoc, reset ty le ve 1:1 va cap nhat ngay len Bang Dieu Khien!
#   + V47.0: Khau tu da hang muc, canh ngan keo mo don, canh lat don/doi (Blum HF &
#     Piston 2 tang), xuat Ban Ve Ky Thuat 2D chuan CAD 2D NB (PDF/DXF/CSV).
# ==============================================================================

require 'json'

module NB_TuBep_Pro
  extend self

  VERSION             = "51.3".freeze
  DEFAULT_GITHUB_REPO = "buivietnam2002-ctrl/nb-kitchen-sketchup".freeze
  PREF_SEC            = "NB_TuBep_Pro_Updater".freeze
  DICT       = "nb_tu_bep_v46".freeze
  DICT_EXTRA = "nb_phao_op_v46".freeze
  ICON_EXTRA_FALLBACK_B64 = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAACx0lEQVR4nO2bv2vbQBTHvykldGxGZ3EWT4aQv6GDa7qbhuyZOnYKGJWaQqeOmbJ0TMle3AzZupdAoNClXpLRGUOWZDDnnJ6eTneW7t4pvg8YrB+W3/vo6c7WnYBEYq3ZcP3A61+fH3wE0hS3bz855WS9c+yJU2xFVO7UtsQpVSKMG7nkXx3+qBuTV+5O3hfWmSSUbqDJx544hYook/CCW9n25IFizGWXMivAdKA2YRN7QYBuqs3JK/QcuCqorIDnTk6Az7M//Pqn0eO5YKqClyED4SRMj/ZChlAgqAAAuDg+XL5/8+GkICW0kOACdHQZAC8E8CtFVACFCgH8V0lUAjh8V8nKAibDTWTT+1U/vjKckDo4CZgMN3PL15enueXt3f1awUhQ+xL4d/YFANAbjQtCgPilNNYGKBE6eSl/AQA7x019YzN4bQSplN5ojP8/Pxb223n3zWcYRoL2AmVVQqWEFCLeDepSeqNx8O9P/walA5AmCZAOQJokQDoAaZIA6QCkSQKkA5AmCZAOQJokQDoAadZegPj9gDrMfn9/Wji4AgB0un2nY7RSQC5xws3MTUTrBOjJb51PCtvngwzAQoSNhCgF0MEONRiikucSV6ht80FmJSHKRnB6tLd8AQshpuTng2x55hVqP3VJlBFlBegsx/wOzImsSpQVQFFn0VT6HDZVULsC9FvZ3H3/2HEWoI8IZ9Oncb/ry1P2vr4PKfR659bbVouTANNwODcIykmJrUq8NoJUSlNVQs+uOvOubQQQuBewrRJKp9vHzewK80HmlKQS0+n2AWYSNUB6AX1CMTfr2gfbu/u5lw/0XOik6ei6wTIJ6hcd1wBunU9KL4uqX4LsFPKY5wvrfbrpvwCwSN509gELAUDcEsqgyQMOAoD4JQC8CFXytg9MpEdmqg641g9N6bRNRGOPzVFiF+H64GQiseY8AlkdIYMU9yu4AAAAAElFTkSuQmCC".freeze
  ICON_CUTOUT_FALLBACK_B64 = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAACt0lEQVR4nO2bvy8EQRTHH3GNREet0F0UCiTiH6CQaO8SufgRhU6p8auR6CkEl4uEP+AS/AMKIXKFVqE+nUSjoDjD7Nz8nn0zt2Y+jd3b2dn3vu/N7Hi7C5BIRE2f6Qmz+x9fGIbkxd32oJFP2o173XEWXSGUjYrmOItKCOlBnvMvp5OuNqEytvbY9ZtMBOEB1vled5yFFUIkQj/vx6I7D9Bts2gocwWQdVQkdGzvEoBWCtv5uYMWzB20UK9B+8DLAmUG/HcyAviMvk9kWTBg02Hz5sbRpA5HLb3+yvdlrf7GdkeNbYh+CFhlAKFWW3W6+PTmtVY/Dxudv6IIv+y+WtsQfQYkAUIbEJokQGgDQuN0F7Dl+WIdAABWnrL740sn0vNcZnsRXgUgjqqOq4TIEy8CsI6/7a10NhYWM/vDO+eZ9kSIqeMZaf+NxtnP1ryxbegC0M7/Oi6AJwR2NqBOgibO09BtVcPGFS93ARPnXc6xAU0AEjkXR8i5mFkQ/ToARQDd6NerJahXS9I22FkQLANGrt65277J1MplJbE8i5eiqC9ffuZ2jduticw+/ZyAfkYQ/RygvRCiFSU1PFElRzUHtJvdad+uDMGh4NpkYSRaFJGV4MK8+UowWAa0K0Pcbd+gCEAiRSInYvnyUznuVdF3Jfo5AE0A3SyQgR19AE8ZYCOCi3AmoApAR87EIbot9r/D6PWA8aWT39sicUx0e2RF8lEZ8lIRIo6wQsBPTTCE4wSvNUFWCNFxnwSpChNHpzcXM/shSOuA0AaEJgkQ2oDQRC+A013g74mMHeQdIdd+XEgZYHOSTeWFB6kz5tWfDZkMoIuFvLeui4qoIAqQhgD/dfn/9MaoLPoAGhlQ5KGgYztXAFapIoqg+8FE+mRG1WHUH03RFE2I3D6bY+l1IUw/nEwkIucb3NULQlWHG+IAAAAASUVORK5CYII=".freeze
  DICT_BOM   = "nb_bom".freeze
  DICT_DIM   = "nb_dim_v46".freeze
  PREF_DIM   = "NB_TuBep_Pro_Dim".freeze
  ICON_DIM_FALLBACK_B64 = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAACZElEQVR4nO2br08DMRTHvywIHIbMITELfgshCAgGwRIECRkWgcJNYPgb0LNgECRDYAgThJDNEwwSt8zgUIAgXbpe764/rn2060fdbu36vt++u9vduwKJ+WZBp3Hr8evHVSBVMtxZUtal1DAU4SIqRhQ2CFW4SJERuV/IxL+dbFcVk1MavUFmX54J0p2i+FCEi4hGyEyoiTtiEQ9kY5dldcaAoh8IkTINMwbwDsUgnsFrEbOgMAOKaPQG0pONK1yNNzXAdPYnN+8Vh+RmvLwsMM4AAHhaXrUK6j+MZ2wACwYAVg7XKgmGYrxFk078DGx9fqDRqyweKS7N1s4AUbxrePEuxtPKAJl4l5dLH2YrZwAfjI9j3td4ygawIHyI9zme1jnAl3if41n9D4iBKA0Yt5vKbY3+BwD+b5ZUx2Pix+0m6v1RafuoMoCfeRXxgEUGvL7cG/W7exgCAPZ3W9p91zf2AMjvBb6vj6fbtc4VJp2/7bITaRQZIIrXwTgDGJsHZ1rtu6dH2v2eby9nPvOzyqc9E69z+Qw6A0yOeZGgDWCiTcUDgRsA2IkHIjDAlmQAdQDUJAOoA6AmGUAdADXJAOoAqEkGUAdATTKAOgBqkgHUAVCTDKAOgJooDdCpDEVnAHtErmqC9WNx8ZF1GawwottPBb4+4LwyREmVlSFjA1iZypTzC6vuM5BWhijIqwzV+yOgr/dSxfQkyL9K7vMVWBt0KkO8Jl5r0FeBKipDmQUEMb4xnjf7QEkGhHIoFFGmIWOA6FDIJqgsmUmLpop+aK6XzfGEaoT1wkmRUIzQWTqbmHd+AXrx59HT6CyuAAAAAElFTkSuQmCC".freeze
  ICON_DRAWING2D_FALLBACK_B64 = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAATUElEQVR42u2be7TeVXnnP8/+7d/lvZ73XHJyqVZEgYSTG8EBjB0FsbK0OGvQMaXUitbaRafOqtoZLOPUGBzqyNKxThV0bFEoRc14WTODS6FSYgUHlBJSE3LDhGBykpycnPt7+132M3/8zi3JyUkCBtPavda71vu++/fbez/Pfi7f/TzPhlM1VeHh9ZaNGz3+qbSNGz0eXm9RlVM9ak85kEgGpFO/Oy44UOHZEaidY0SPAOfVGN39K+OsW5flf27IaZj+fWKTk+46gIiWHljfa0P/Wsn0WpSlKIvJHMqpuftiNkEUz4BwEGGHenJ/2k7ur1+zYWA2PaeWgPXrDSIOoPa3t/4pnnmfBEEvzkGSoakDazhxqF84B0BBPFPD95aJMdf5joHa39762RGRj03TtmGDO7kETD5Q3fiBLtPdc58Ug2u03oIkS1EVjBE8kXNa/zNVnFNEFN+zUorQRvyAOzp4w9i6Tw8dzwQ5Xuwr37ulyzPl70gp/Fc6Uk9wagk8IbLQTGE8Bplk97kmAqpQCaBgoZVCnClGUqmVfK23f5y5iTeNv+HjQ7PVYYYBG9/use1ira01D0hH8Q06PJGA+JR8GGqhDz2LbhmAo62TWY5ffFOgO0JW9SJXnwddEdQTQBPpLPs62vjeyA/dNfQ9Laz7X9kMA3Sjh6zLag9u+M9SLd2mIxMJik/Roo/1o/dug4EG+AasOfc2f7Y8pw4SB71F5B19yBVLoJGCkEit7OtY/cMjb1z/Z1M0Sy76Qvk7t/RYv7ADY2q0E6EciP6/fvS//wgiC8E5aPhOJggCxBm0MuSDlyGvXgITsRL6inMjadJcOvGmjw+CYtn0UY+rSL3vFt4ipahLR+sZgWcYaqH3boXQgm8wKjjnSNMUETk3hUDBGMFai/M9UEHv3Ypc1AVlX4gTJx2lLm+MtyDcxcMftZZNm3LpMe5anCoqSmTR/707F/tqgHHQaDaJopDurk4y55AZz3O2PNoZq78Rod2OGR4ZpVQqoqGBgQb60LPIby6D2ClOVYy7FriLTZsQFHnZpvXhaGy2ENgLaacOK0ZvfRTdM4Ip+jQmmlyy8mI+9V9vobenm8xlKIJTxf6cvaKD5zWukjunNM34b3/+Bb76jfspV8u4RoycX0M+8hpI1RFaQ5zu6gjcqn1XbmgbBB2xUUGVJSQOPBHGYvRoC7EeWeooRBGf+tgtrOxbSuociKFoPbpDH+sZrDEa+DazxjDnxzt1f+jbzDOG8uS4YkxOkQiIUev76czvEz9iDE6hq7PGJ2/9EBcvfSXNRhPjW/RoC8binLbEocqSERsVEDRHgmlLBZNOuzeZcZBpltHTWaN3QTf7+w9x/U238OzRUTYsXcxNv9qhqx/+qYybYKBa69k9cWT/r01txuyN8cLCQFTt3l2fp7/c0b37wP59v3bbsl79j+d3y+t/sJexNFMrIjYsHClWOveODfZfftz7M2pjDI1mkztuu5nfeMNaFi1cwNbtuygG4TH0ICCQatrSY6CwonMKnQDOObIswxjD6NgEY6PjNCcqBHEoH1gYIcYrdxbaLztiC8ejSwEIrV+uRO2XDc7T31Fov2wfJV4bIe2JOuNj4wynGb4IJki0lXnJ+Nj4SVXAGEO90cS5HOQlSW6s51aXmXOMPW3DNDmYtRaxFjUGrOWPXtGDNVJCKSHFkyloCU6jf3ERQTgSpwS+xUfwRfCsxfet+NbOywDf2ul1ymnaEHvGniZvFD2DAV39yF5piH+ks6Nzz/DRw5fPJeI2CI+UKrU9o/P0d1Rre3b3919++7Je/ffndUrqNJ8rn3Ty0ekvJ8ipqjL59BlZzzNmQKZI0TPcs3+UvxsYk8ONNuorWStNx1ttmUvEPQdt/9T9WZbKF/Yeke8OjNNwijcJ2FOXmTTNyDIncxGogPWeX7zmjBggIs4PCoNRlLi9qZEdBGG1VjR+GDSDYtU4F4/NbeSiZljqOHm/HzWL5bJB47GfOXTXeDOu2iAzYhBUiuVyMywUxcXlMUF0EutND2SMIcu03U41tb7tBoKzwgDP81yh2rk3SDUudfb4vX/wX5YTRDZxssgatxjEnbBBAuqyRTi3WDzrEDlBiI24RRNpuLgqSRaGVobvu2Nf/R9/NOIKRa8UBd7vXvfGFZVScYn1PScKnkziBcClTp2qfP3BR/Y9tmX70SgqrNGcAXo66nBGDEjT1I4dPXh5Y2iYLIvpMYLzC9TiQ4zGRYwnTCrtsQQGIRJ4uHYbddksrCcYcdRTn7WFx9kn5zMcLGL86MGV9eFDaKNAFgYUQp/n+g+xa89zGN8yEjvKVrCqdHZUWLtmBePDAyuaw4ep1+tTVMtZsQFT1BkyGlkoV2SPcXvwTm765qv59tML6CompJlM+l5B2y16f+cPKS/v49Bf/yXNZ7ZjoiI4h+cpo03LFeeNc+fvfZ0vJh/hf6R/hEems4wunmdk157n+OZ3NrGks8J7fqXIg4MtHj88zqqlL+c1l65gyl6edSM4NYFiCE3C9viV9Lc6uPPf/oDLdl/J0Kglso5MZZIBTciy/HurRdaYQFUxmtHMhM7AcddvPsr2/gV8sfl6KsuEkTkgifUttWqJb132Ei7rjnh/M+X1j+1Hg5Apz/d8jKB5IbEHXxwjSYl33HsZXiB85T1bwFjUeBjPQzwP8SxTK8QYxLMYzyDGo+0C7nnXT+jqyHj3PasZnvDwvUlndxzHM6dYVc4LPUgyunyh5glJ5pAXEKExz5N2BTRT6Ahjdh8pcONfreFVy45w22/s5MhEgCcup+R4alSxohyZCPjwrz/Da1f38wd3r+bJn1WpFVMyd+wcU87fN8JQ6rhh6yDfH2nxvqeHeGS4RcXmh7JZz/OiqMC0YXRCVzHh29sXcPu3lnHzW7fxjwcqfOlHL2FBJSE+7mXfUwbrPr+1pp8PvfVp7vz2RXx18yJ6K2MkmRCeRI+dQsEIT4zFvOmJATwRil5+AJpal744OCAa9ILI2aBgEOkBTOqEnlLMrQ9cwMWLx/iLd2zhqQNVth6uUDGtGTdqlKMty4WLG9z5O0/x91sWcfP/WUp3KSFtzdBsg8KwDaKWCyJjA19kch4lZ0IoghGhns5ibBANe37Y8u2Z4QBzxjig0rm3UOncVah07hUxbjbXC37GH25cwaGRAl9+12ZqUUo7NZhJpxCnhoKfcfe7nyROPN77NysJbXYMZAAIq10HCqXa7kKl85liubbXiHHHxguYvfOqQLHc0R+UO3eEYdjSWd7qrOCAiaFhkqxFj8sQMZMiKoS+Y6Rp+e2/XMOmmx/h89f/hLfdefGk9ECcCZ9569OsOn+Yaz6xloPjIdUoJVMztWIBqA8eWN6YxAFp4JO5Y5iEPRYQiwCjQ4f7WsOH+ibOEAe8ICN4wjnBCdVCyuPP1Xjvl9bw5kv7+cCVzzLe9mjG8K/PH+bfXb6fm/9mJX+/p4uOKCWH9/POoccEfRUGYkczU4zMjVHOtheQY0MmJxh5As+xc6AETvjVziaqeRA18jNiJ+weLOGJzrdHcvw8RqDtlE5fuO3CGmuqAeOJO54J8mIw4OSDidJODV3FhK/9/hPs7K+w4bsXUAozIguP7etk1/4OvnzjZpZ0tGjEHuY0bLdMZrwKnvDXfT38yStqbFy5gL6KTzM7/bP/WVWBqUB5OzXc/c6nqJVifvfuS5hoe1jjMAbGmpYb71mF8Rz3vXvzdEZO5NQqoAgFz+OVJR8c9ESW7sCSzWy7/kJVwJopcPNTXrv6IDfds5p/2F+lo5DruVOoFlJ2HSlx412XToKmXRypB7k6nGQOnfTv4jIGxhtc90Q/Dx4e472bD7Lp4BihS6eA0PxKdbZwgILxjXK4HnDDmoPT4OZrmxfTW42JGzNrSjOhu5SDpk9882I+9LZJ0PTjl9Ltt+bEAUHoi3Oup9bRISsuermMBSHvP+owYcSqi6osWdRL5hz2eeKAM48HVDr3FhLaUaUzFDFdRtSMtT0uXFDnjmPATUySnShgSZaDpo89+Er6luSgaUt/B1v2WRYZVUDCatcBLdWGskLBK0WRVZXutZcuN2svXYERncT+igOyzKlnPKl0dPYHxY6BMAwvPevxgCkcsMBlxOpRsI6737X5OHAz/9xToOmH543ypXdt5vW3X0I7ESlKjgPqQ4cwhSJtEe791neGKx21A8ODh5fPQZh4xnDwyGCfawz1jY9PvDjxgKkQe+wsn37bDlafP8I1n34dBycKdEQJqZuVuJgNWURwGCI/Y6Tl8467XsXf/adH+dz1T/NBLdA5aw4RUeec7Nyzrx2WR4fqQwdPuqIwDDHGTIfLzvphyMMx4SJeU3qSdSt/xIfvW8PD24r0VsaJm5MHVBFcuwUuj5RpEuPaLcQYYqdUvBaP7Ix4318t5XM3PsSe+kN8uXUB1kNEJHdvIlIIQykWIqtRNJ+Byl96EU6DOerDUNAG27IVvHf4K/x4+WKW9QkGPdYXqSNY/FKyibZ2vfntUrvyzeDN1Bj0ivK9LOQz4w/wE+8SPIU4VZIkxSUp6hxOEkycuHaczJsXSJIUVT3rDNApD+qFIVmpxE+Ca6T3Ymhb9ATtF3Axog4pXniBijnWW6tAd4Z8tbWUTNBeH2lVS5jOCl6hiDqHDQtSqpZ9LyvPy4AgtASBf5YZoCpqDK7dZP/nP0YzTvnsB2/g6ktWcOOt/1Me2/YM5UKE05liLC+MxqKOnp/VBw70zabeiKHRavMXf/xOrn7VUt7/5/fJ+t9/Ky///IcJ8rPhFC8XYL0u0knYN9cuGyFzGZmFOM0m0aGcDRxQGLRh4qznSfuZbTQmGlpM39ZVK/iBOfzcUGP7U21bLRmXuRweKmL9cFiKlUOt0cGeqf8AjGdoTDS1nLW6KmEQ6OH9I0t8qWzJDnsPDOyiVCriZlI/FhFIsvxg4JnpaJMYQ2uiwQWlHt6+cDntZsrZwwHVzr0F5yWBb0U8I67cSv1CaWU7c36ld8mB4sKXDperFevczIldjEmMZ9NyofTMcWIrrtxI/WJpZTt1fnHBwoOVsFR4cGiL96c//Bp88Smot3JinUKtAL93BRweh41PTdYDZbBsEdywnNd1X8TbFy5Hz+BceOY4YLD/8omx8elEZL3eJI1blEPD8ED/ivrgAbx2eTpLC+AF4WCx3LlrfOjQ2hMyuvUmabtFtWQZOXJoWaPdpmxDbKFKdURJR7Ic1qQOfeI57Mrz0acP4R47DIsq4BSzdQf1/gk6/2zFGR+KXxAOUFWi0OdTX9w48q2Hfnxgx0+f7StE0WxLPAlaJJtM8+lsIDPz/tdGvvrAYwd2PPPs8igKNGtmkiYJXL86P61EFp4dIr3jUYgT1BNcd4Hgk2+BrgL83+0kn/0eyfefgSvI3e6LERRVVTXGyJPbdref2t0/RHtCrDWqx1Zpz/Vdjn//8aefG+osOowY1PfgrsdJf9BPoi4XdZO7D1lYQXcdyUeJLFQiZMViEIOONnnRcMDsViqEUqxU7ejgOKrP730vqlqTjc1EVcZaUImw16/KK9VaKbKwgvfGi8ge3JnbhcDmTIgzntfEPy8GZE7JnNPnuQacUzRz6uu0t8HD4AUW6VsCBT83gnGKDDXxHKgD2TGA/GwE/cpmvGKIveQls6KEP2cGqObjGiMYYzDGTOu6l/8WY+YOL5yq3xiD8YyYyfhgWzOyojJyYAC96d5ZZiPGfGod7qIOeHQn/PHX8z7fh/9wOfWLuqYxgZ6pF5B58go5Ls9rheqNFhP1BoHvzzAgVU0kTBuNuXXwVP02VSU1aUSLRDNeYTu46kM3Un71frKpWLEIJA5z8SuQqypkL12eu8DM4fUtprG6l8v9hfma8oTqPEZMdAqw5wywkWg7tqKzMtdTgNcI7TgmTTO6umrc8fGbJ6vRmUZq1rddYVhYVZ8Yn9PonU5/EESrkriFC0TWlfpYd00fXDPP1l1yclENAp+JRgNj5giWKShYbJTPjSK1Ta3mqJh+fHMh7VSpBiLdETrawi8GDA+P8onPfIHbb/0T3nz12rkO24FCMI/mnbJ/KoqTpBlxlqHOHZP9mA15J8VxhigR1OQ7EniWz911H09u2UqpVCRrJshLylANIFUl9ERi19+Rtpqjilg++jpv34YNrdqDH90mvr1Am4kj8g2remHnEJk6SqUiX/nG/WzZtoNFvQtI0jlL0E4VgTmtfpks5DvT8KaieMaj3mjwD1u2ElgfJ+SV46t6c28xFjvxrWiSbNt31YYW619nLVdeCRu+jzpzvxi5DlGhlSJXn4dueg5GYzQwlMsldu7ey9btu09GhZwufpi3/4VU3mpuUIvFAmqAVpaXzV99Xn6BQlQwIurM/QBceSVnVC5vkOl43LnZ8uC8I3eZp1Mu/y8XJqZf/qW+MjOVouGX79LUTHnlhg0AJn7PbY3g2lXfEBuulkrhQpwTEpfSTnNEElkIvHPzE3p5ErGVOhyOwHpSKXr5tbmj143/m08OAYarrtKTW+ZZ9+qmL05Gx12cPEcFAAWxBnwPjEFb8QCZ++zIr3/kNC9OHqcOvwxXZ+cn4viLx//kLk9zysvTpxUF/ud8ff7/Axyb0LKX7H8qAAAAAElFTkSuQmCC".freeze
  ICON_AUTH_FALLBACK_B64 = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAUwElEQVR42s2bebRfVZXnP/vc+xvub3xT5vFlgEiChCEhzSAGhIiIrU05Y4kKOJRS3aBV0AsbKFlV9rJKQUpcYlSaLks7AZZYAcJCmggCzSgkEAJkDpnf9Hu/+Q5n9x/395IQ8pK8JFTlrHVX3rq5v3vP/p7v/u599jlHOMymN2GYjbzYj+E4bacDbEMBK7dgj8lLdQmO6vFr9LD9VkSX4CjIwZ5zD/YCbkbkU0QAerc3IXRkdhAyT5CEtcef0QlHVJKsdAPWiFReh1bfb8IMxwh3OLqLYAEN7sleqPDNhuWDaUcKbvI4H3oLDdWwcU/2eVFdvOqp2v+WWwh0Cc7QYO7b5IDG34Ltub2jUGxv/pOblCuxUG1AFGmUdFFj0OPV/maAUcTJp0FS4Nf1qVLJfHn0t8pvHggEOZDxA3cW271cuDzpyfzygEbGQDZjDQo9g0YaPogcf8YbI4wtWsRVbTZEG4HYYk7cILR9tZp+uO2r9ef3B0H29/kd08d47bbyeMqTeYODGuTSmmiEoktfyMqDr3qs3p1rWic7mPHSVUUF/sPZIGJE/UaQajYqhe62SnbhzDp/uaCq49pDGayaMJPGVehvBpyX/3J1leoeF38HAEYEW16c/WWuKF8aLGmQSWlifU9Cr7qnQ57c0FYfO2H8hnzW8SPfTzX9pnfUPd+XfUcp+W4y4aeSXr0WINu37Zw43uvv+PnlvXrR+2pSqpmomBen0bSr0s3UuWzrL3MzKhKPIEO0qP8ye346w2PlKmEmad31PUk99wdjpe507Thxxuitu3fsGF8aGBwVRZF7ND02AiKKVUEBRzQO3vZI/UoBwRijmVymf9z4cZt399fymzftmH7v1bv0snkVKZVNUGyXRG1Q/y775epNQza/A4Dy4uxDuax8uFqzVoyYi388Wl7uGb9zZnfn9g1rN54Y+L5nHHNEAyYCjgGrUGsIfgBeKr4/pCnZtOI6YC0xP0cOslhrMcZEE6dMeqtaj9x675YZK67bodO6AhSjNrK7q9abOerK3rIq4qoiIkTVu70JDnp2tSZkM2r+11M5eWJDW33+qaO3rH1j3Zwg8NPGNYoiHCK5eKcwxQ8HIQxUIJWAWZMtnz/f0j1K6S0L+axy10MOL68Tegcg40E6GX/FKqiORAiNqqqzecPmWTNnzXj51Z7O3T98tDbqri/2aKmiFLMyJmw0zwceYCnGZSkGiMJI3p/xTKFZVYuKLFvlMWbi+I27tu+YGPjNtHGcIeMPi+LGQBhBuRb/O7Yd/uJcy2cWWs6dbfHyCkNkUuGz51leXicsecLhvqeEddsFVcimY9Csxsw4LLKJKKqyZePmE6dN7l7zxPq+jv5yv+MlbYhjjIMuAB54sR/jtnL7KIE5DQdSCaLeQUms2ZnziwWn2bNlcJQYw6FGXSQ2HKDWhEYDink4d47yuYURF56mTBmvkFAIlUbFsGJlip5BwyXzGrS3WU49WTl1jvLty4SnXxfueczwp9cMO3rBdSHnxW4U2UOyQsQIzYbvSVRP9/ht/a9u3dF17gm+EAJwGsD6duyeTFBFkyCIQN2HyM2WosBPR5F15CBB35jY8GYAlXr89ynTlEVnKJ86N2LudEU8BVFsVXh9Q4KHXkyz7Pk0a7a6+KHww2UhF5zc5L/8pzpzpwR0jom4dIxw6VmWTduF+54yPPic4enVQqMJmXTLRYhZocPFBlVp1KoFJ5UfqDRNF3uCtibfnQrr3veIQCaXrpQHm2mNRUL3ZcCQoEW2RfEQxnbApz9g+dhZloUnW/IdLXoH0Lvb8NjKFPc+4/H/1iQZrBtSCSWTVLIpZUe/w+JHs9yzIsPJUwI+saDOpac3mDwmYsoUy7VTLf/14zErHnrO4d4/CWu3xd3Je5BwW8Kp746zzWYjm8gWB9x3arceejJkVYaL3c0A6g1Ip+ADJyuXzLdcdraNKZ5SiJT6gOHlTUnuf8bjsZUpNu5yEVFyaaUjZ1FtdVgh6SrphGIVVm1M8PxbSe5YlmPBiT6fPrvOmTN9OjojzpknnHOqct1lwsMvCL972vD4SkPvACRT4CWHjZHDBhR3pHEmUpgyWvnEWZaPzLec9T7FZFtS3RTWvJHgD6uSPPCsx8pNCfxA8FJKWzZWsMjG1x4qxVwlavUwk1JynlJtCL9/Ls2/PZ+me3TEx+Y3uOiUBvNn+nSOtlx+iXD5hZbV64XlLxqWPmlYszlO70aSTbgjiePWxpRbckPIye+PxYxI6d3l8NgraR58McWTr6foKRm8lOK1KG51H6MBjBMDFgXx0DhO657FqmKj+FZbNkZlW7/DPz2Q46cPZ5l3gs+iuQ0uPaPB5LERJ82ynDTL8rVLhEX/PcGLa4V04gDucDQAiLBHHP/1b0JmdSv1Hli5OcnyP6f5t+fSrN/pAjHFRxXtHp+MdL8XAbZaQhwXU+xEjMGWB7DVMsbLxnJvYxcZ+m3SVbyCEll4Zk2SP76a4vZlORbNbfKRMxqcfaJPNqXcc13IB69P0DsY68IxA0A1Fr0wgM27hURWKZUcrvhxO5t3O7Rl91Lc2jjuvxtFg4Y+2Ijc+Z8ks+BC3DFTEcch7N1OY9UzVB75DbY6iHiZdwR91b3vzHmKEaXeFH79hMev/m+G5d/t5Zx5DXrXufQOxhiqHmMXGOpI72DsZGEYh8CugsWY/Sh+IAqFPk62QPtVN+OddhYaxemhKiSLnaRmzSGz4CL6fnYT/rpX3wXCnnpHK012DHTmlYFqLMo4UKrGaXVhBC5gRprPl+tAKOSzlrHFiIZ/GJKjoDai/aq/w5t3FrZURWt1NAwhCtFmHTtQxR03hc5r/hGnYzT4hyg6tHKPnKeMa7cQCeXaEUzMRjL64sDKjQJNyGaUMUVLYA+husZBa2WyH/g43mkLsH3VmKPG7BUXMeC6aKWKO6qLwmXfQIPmIasukYW8F/cD4r5F4d6M9JgzIBak1q+01ffDQc518c5chEYaGz5ccxxsPSD9/nNwusZCEBwSBJG9dE+67zEDUgl4a5vQNyCQVk6ZGhBEMnwfRSAMcIqdJMZORoPoELQWiEKcfIHEuO6DssAINALhxHEBXW0RNISVG2VPhD32ALQ+WqlLrMgS3zusbxkDzgiGZwTPq+7FqFQbYRZ0JCIYhPGkB2ByV0TC6PCIq4LjYgf7iXp3II45+PCognGwtSrh7rcRJ3HQ563C5FEROLFm1hqCMSOro4zIBRIu7C7B+u0CDkzsjDByCMo5Btuo0Vj1NJI0B5/UW4ukkvjrVxPu2AzJ5LAvF4HQCuM7LKSU/kFh7XYh5b5HLvAu0VFIJ3RPseJgRhkvR+WRXxNs2YLksnFGtX8voyhGOIwYvP8nrTKfHDw5E8ilFWyM65FUFEcEgIk1jZfWClihe0xEZ8ESHkzbWlHAVsv0/exGor7dmGKu5eMKakEEk80gjqH/7n/Af/MVxMselC2qkHSU2ZMCcGDNFmFnPyQT7zED9v1lFB0iA9yX2l4Gf8Nr7PreFVRWLEOrJcQkMQkP/Cb1155l199fTeWP9yHZPNjo0K/VWJOQd4bDkbQRp8JiYNMugabQXrBMHx3yzECSZOIgYihxKcaYNHbbDvpvv4HS1Cm4k6fHc4GdW7FvvQVBhJPNoWpjutnh/T+IoLNg6R4TgRU27ZIjcoMRpw5iYMOueN01mVS81nRXDuI30oypEk0sEJ46jfCETqKOJNaJ4iUpmYrTPxFn8yCJl7bhrOtHQot6iZabDCPKDmRT8X9u2hWTZqRLdiMHoKUFQ/G34B1s5EFqAdHkIs1LZxLMGYVmk2AVCd9ZYg7HCOHsLvwLpuCs7yf10DoSr+xEkw77hxpp0T+XVlxHj2pZaUQaYDUuRr6+xbC7P84GT5oUEtoDZIMiSC2kuXAqle+egz9/fHyv4iO1IObwPpfUA6TiQxARzuigeu2Z1L9wMjJUQtrnAyLgh8L0MSHtRQsN4cW1ghlhCDwiBgzRb+jyQ4YxPqD+hTk0L5qO1AKkGrQWDOQgOtH6sxHXrpsf6iaakCd7+3MQWHBlz2gbib+tdoRZ6dFGAac17641QRIwZ1IQh8GhLNQIUg9oXjA1Nr7i782jRxJvjSDlJuHsUdQ/OxuxewvTrgPlhnDSxBBJKyKws19IOCMHwYx05I2AH8Dtv3N4dbXDhxY0+MaiKtv6DGLANEOiSUUan50dU/2wpozDZ5FSauCfPxX/7IlI1cdJCFt6DOfM8vnax6rs3GW47T6HzbtGngUecR7gOPDrxw05F1JG+P4XS3zvc2WqviEKFP+i7li8Ij1y4/d1p3qI/6FuyCYoleHrF9f5w629jJsQMboIS/9k6C3HieR7rgGq4BqoNuGKH7rcf1NIRx6u+/QgY/MB1/5+DMGpY2M/NsdgG4kR8COiKUWqc8bxOX2TS+c1uPU3Lk5CWL0eXlkvZNOHmZQdCxG0Gi9CPLVaOPe/udzztyGnz3L4/AfLvN09gf/hJGnXJr6aPSJ1xARoub51HUxeWbGixk+XOUT1WCiNKxS6EqjIyIf/SAEYKkcVs/DmNuGSGxP8/taI+e+zVCe044cZelTwskLC0SNKUYfifaQQ4ZC882kav3uNtTgU5o3BmT0GdQXdOIB99m1MEKFpBx3hx9yjYWcYxSCUavDRGx0evTXJR098m7D0DPlEwN2P5Ng5YMimdcT0NK3aQzJtGBX289b9q0l2eXhXn4me003oxhsPRCF4bTuNn/yJ1MYSyWx6RCC4R+uiYRSv1pZrsOjGNI/dup2/n70JasLFk5J85rcdlOpCNhVPng7XeKsQ+cKtl5e48+GQUBxSV5+J+fAsdFcVi8U1Dj31QX76F1cQnXYpt37mBmqlCsZ10MN0h2OyBTaKIJOKS+bnXJ/mVw/nIJ1m7lzht9+rkB+dpJpM4bQlsfkkOsxl80mkmCTKJ+l3Utx1Q50ZJ1heWOeSO30Mcu40Brb1UiMkmUjSE1b56oyz+VpxLn91xoeY8cmzaVbqiDHvbRgcThPSyZgRV/7AcPeDcfyfO8Vn6XU9FFMRgxVISGtZ+ACXixL4SqUCd3xpgP98YYU//NkBP8SdM4Y+W+ebUxdw0agZ7Kr2cF7ndH4w62JwhGvWLefptkGyaQ+r9t/PBfYHIeFCPgtX3uaihHzpo5ZTugOW39zD1+9s59m1CTpzShC9K+eh1hTaspZfX9vPeSc1wTekk3EYKBFwTffZ3DZlEYNhgyuA78/6CHk3xa82v8AdG5+mI5MjiteN/v0ZsO/SlSHeznLVbS6LHzDgxtWj336njwUzA3rLcdr6DuN9oZix/PbbfZx3SgNc4ZnnhbsecijkBNlQYl21j/5mjYKb5v4z/pITcl08P/A231z5AG1eBt3Uz568/D8KgKE8QQTymRiEv77DRYkN/M23+1hwwl4QXCce+YJnWfKdPuZOD0AMdy83XPC3CXb1KSbnknlpFw/+8Qk+/uYS+moVAHbUy3zq+X8Bz8WUfewjb8SrI/YYhEExoqBHDNBQvaCjCD++3xBZl3/+VkgxY/nXb/fxuX/s4Jk3EyRdaM9a/s93+jhlWgCOcPeDhq/8yI03RTlgEaJGQNfilTyZS/EJI3y4bQZLt69ihxeSrRrCO5+CTQOQT+63Jt/aNXYoAHSfhxTwG37adfOVfXKSIwIhiqCzHX7yOwPq8s/XhLRlLEuu7+VvflnkjW0JfnFNH92jIkgIv1pmuOo2l3ymFQ6Hdkx6CfwNPbTfuILnLtjIEye246XSeFsrhMvfiI3P7We8gusmGkEQJOOoKEPWvHuPkFh19kw3DTTr1WKq0LXbOEZVj25KEw6B8IBBcbntGyF5T/nRl0rUfYmLGo6w+AHD1+6IR/5dJUGrSDpBVPfxlq4mm3CwKDaIIOnExu+fAAl42dxgpb9SMMbuC8weBTLl+IwN4sgqbLzffnRBdVp7JVMLDJlspmTtEW5cPQAIdy4zLLohQW/JkC5Ae6dFEf76DnfPyA9b4bXxYoAtJAnTDjblQiHV8nvdj30qruuGbipbKUip46RxIUEQm66YVwGm9WPMB1uSEUSyMgi0CWJMQll4Qp3t23ZOGjd+3EZjjFU9+q3xYQRdRXj8z8Lnv+9y/wrDvyx3uP7nDj++19BR3Os6B12kjHTvHtrogHtp1VrLuAnj1m/bOdh5yrhyckK71bovphWqXgA4/YSh3eI3YbgZrfwi+6yXljPC0NremmPO+p9jRXOT1ueyCX/Lhs2z4uV8OerzAY6J9xtZK61ikeKl9pbZjqapqlirdI7u2trW3ta7evWGkx/+qx0sfF+NesPBMbZW9pk5+qu17aq0EJmNiKCuo3c6KaQRiI5vC+Wuy/t08+ad02r1yJ05a8YrqVSqaq2Vo7nUWglCK0nHSjoRiZeMJOVaiUIrUXTk77TWio2sOI7jT54y6Y22jvaeV17actJ3L+6XC+bUpFwzUTaPhFbuH/3V2nZdgrP3vEDrtAizcauVzBNZz5xZqmhUyKhz30tZ/eZvOmRAu3ZNnTxqq7HNVKNaLjSbjSzHSVOFZCLR8LK5QZPOVrfvGOys9O+c8t2L+7l+0QDNUGzCBUFLVt156S8OrudmRG5h7wmFPeeFflGclkkEL4hIe7VOVCxY5/WtSX70aIEn12ejHr+t30nlS6l0qm5Vj4uTQ8YYDQI/2axV8gUpdZwyrpz61sIKF8ypUaka6xis54lbHuSThasr9+57bkj2Q9KIYAd+5s3LZMwjCUfaS1UNMkl1E0mlv+zIq1tdKk3BMcfXqSlVxRg4aWzIhI5IUaVUN1E6gZtKC9WKvTp3Ze3nj9+Eu/CW1p7xAyU4Q+j0L86cmkvJL1xPTm1WoBlolHBRLzlU6DweT84JTR+agYhjxMnmwW9qn+/z9fxXqksOeWxufxDevL2j0N3RvFYtX0kkZCIO7MXuOG2tFKfZ1EFjuK9eN98vXn3gM4MHTXH3PW6qizvzYaq2EDXzm4HONwZXj0MCOAYV16zE2pWh6KPZL9Tf3ndAj0RdRZeMYHJ9nDVdgqM3HXzG6x5iTSLOuxRhKebFfszp7dilx7HRnxzVYvUK7OGM+v8HdshvpcSFqzcAAAAASUVORK5CYII=".freeze
  ICON_PLAN_BUILDER_FALLBACK_B64 = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAD7UlEQVR4nO2bv0scQRTHv4Ygdscd+g+YGDgQDQE9Gy1iukXtJAROrCxFkkCKtLEQRMS/wEQQsQj5wZUS0MZLQDAIAY33D1yIpJM0pvCezs7Ozr7ZnTVz637AwtmZ2X3feTPvze4NkHO76TCpPLJzfpHWg9hkf7yLbRerYrsYLsMRQltBNvzHs0dJn+lGKG8e+P7XCRF6QTS+XQyXEYUIE+GOqjALxgP+Zw+bxgEBsmI8ESWC0gPkhiKFUrGmu6GL13UD6ZsXpJDcYHF5RXdPJ3n98nmgjNYEcT24y+3w86eP2F5fDZRPzy44VQ4AG++/KMtVXE2BsNEnttdXMT27ECifmJxSlofVT7tcB9kmrgWhawAhzqn/ZVQcEQqlYo3+lBVaRE6BP7/PvKg6LsJ97kgPkHFttONMBRFjAeI8jMsiXIUD3SK4uLwSGgVMVtybRBUGgWAoZIdBUlklwvETtzaLbx++YNdlCwD4XU0W4t33r79M+kqLmYHhbpP6sRbBpAuPSxjlASIuiyDmAKnmAdvrq04ugia5C3sKuDraSWEL4LLLJ8FoESQRsiREHgXiNsyKCEaJkIwYBUwTEFeIFKAVRz3dGxiAlwnODAx3f3j8RhuXbVAoFX3/68IiOw/Q7QVM0T1QoVSspXldJo8Cpg3yKNAiKyLEFgAIbonbkbbaCxyeHGG3vucdnhxZ69PKG6G0IYOffvsbKBvs60/UNzsPAPRvhEzgft/bre95gN9wgspIiLHKaE1uT1jJAwgyPIk3RMVxneEyVIfajFVGjfKA2KkwecPE5FTcLgK0RtPjGC4jC8GdGtb2AklQzfG4yFMjSghnokDvWh1bQ53YGupM1A/1ce/VBqu+tShgYzfYu1YHADTmKwDMPIKE4xpOWPkuIH6IYGxWIu9jIkRcwwnjNcBGFOCiEyKp4YRRHiAiRgE57sb4HY82bMlCAHzDozzSyncBsY7t/bpI71odjfmK0ahH3Ys9BcLC3Vy5irka0OP1sB/KJVgCiJ+a5RGcM3jB1aw1ATQ9l8RKtB3OArkAN3WjS/cH7lcfKCeNuMLb4HSpyqqXaC9gC8rXG638ncJeHMhwa5shVUz3lzU9uUxu83Pj2AOuRz8sTxirjAIAGq0dnYkQZDi9FxAzTlYesD/e1TGyc35R3jzw/VBKbhwWx6lMvk6uf7nyn3mcPMHEI+QRL5SKoQYn+q2wKWQ4ED9H0Alh6uph+AQI8wIdZNy1wU1PdT0JshCnS1Vjw1WjD2g8wEQEFWkkO4N9/bFSafkMkYjyHE2WTo1EnRtS5gFiRZ16rsM5NJUfm+N0eGsPTsq0ixAmR2dzbjv/AKVdk5tD9rGUAAAAAElFTkSuQmCC".freeze

  DEFAULT_DIM_OPTS = {
    "overall"       => true,
    "height_parts"  => true,
    "depth_parts"   => true,
    "front_details" => true,
    "cutouts"       => true,
    "labels"        => true,
    "totals"        => true,
    "prefix"        => true,
    "view_mode"     => 1,
    "offset_mm"     => 120.0,
    "total_offset"  => 160.0,
    "arrow_type"    => 1,
    "color_detail"  => "#0284C7",
    "color_total"   => "#DC2626"
  }.freeze

  DEFAULTS = {
    "a01_ten_module"   => "Tu Bep Duoi 01",
    "a02_he_tu"        => 1,
    "lenx"             => 800.0,
    "leny"             => 600.0,
    "lenz"             => 840.0,
    "m01_cao_chan"     => 100.0,
    "m02_day_van"      => 18.0,
    "m03_ket_cau"      => 4,
    "m04_so_xa"        => 1,
    "m05_so_dot"       => 0,
    "m06_rong_xa"      => 74.0,
    "m07_huong_xa"     => 2,
    "m08_bo_day_treo"  => 0,
    "m09_huong_xa_day" => 2,
    "m10_cao_xa_day"   => 74.0,
    "m11_lo_lien_ket"  => 1,
    "m12_chan_lui_truoc"  => 0.0,
    "m13_chan_cach_tuong" => 32.0,
    "m14_chan_lui_ben"    => 20.0,
    "m15_vl_thung"        => 1,
    "n01_loai_canh"    => 4,
    "n02_tay_nam"      => 3,
    "n03_chieu_tay"    => 0,
    "n04_mau_kinh"     => 1,
    "n05_day_kinh"     => 5.0,
    "n06_kieu_mo"      => 2,
    "n07_mo_cua"       => 0.0,
    "n08_bl_hien"      => 1,
    "n09_bl_mep"       => 100.0,
    "n10_nk_t1"        => 0.0,
    "n11_nk_t2"        => 0.0,
    "n12_nk_t3"        => 0.0,
    "n13_pk_hang"      => 1,
    "n14_pk_loai"      => 1,
    "n15_pk_dong"      => 1,
    "n16_cao_cj"       => 22.0,
    "n17_loai_tay_cnc"     => 0,
    "n18_tay_ck20"          => 1,
    "n19_kieu_tay_vuong_20" => 1,
    "n20_kieu_kinh"         => 1,
    "n21_kinh_alpha"        => 100.0,
    "n22_vien_kinh"         => 2.0,
    "n23_rong_khung_bv"     => 22.0,
    "n24_day_khung_bv"      => 20.0,
    "n25_tru_kinh_20"       => 6.0,
    "n26_tay_nang"          => 1,
    "n27_blum_luc"          => 0,
    "n28_ty_le_hf"          => 50.0,
    "n29_goc_lat"           => 100.0,
    "c01_mau_nhom_khung"    => "#232528",
    "c02_mau_nhom_tay"      => "#3E4248",
    "c03_mau_nhom_phao"     => "#232528",
    "c04_mau_kinh_canh"     => "#EFECE4",
    "c05_mau_kinh_phao"     => "#EFECE4",
    "c06_mau_go_canh"       => "#D7C3AA",
    "c07_tay_dong_mau"      => 1,
    "c08_phao_dong_mau"     => 1,
    "c09_mau_thung_tu"      => "#F2F0EB",
    "c10_mau_son_vien"      => "#1C1F24",
    "w01_hang_go"           => "ancuong",
    "w02_be_mat_go"         => "acrylic",
    "w03_cot_van"           => "mdf_xanh",
    "w04_ma_mau_go"         => "PARC 02",
    "w05_bien_dang"         => "solid",
    "w06_huong_soc"         => 1,
    "w07_tay_go"            => "bevel_k",
    "o01_khau_xa"      => 0.0,
    "o02_khau_hoi_cao" => 0.0,
    "o03_khau_hoi_sau" => 0.0,
    "o04_khau_nk_cao"  => 0.0,
    "o05_khau_nk_sau"  => 0.0,
    "o06_khe_nk_vat"   => 2.0,
    "p01_khe_tren"     => 25.0,
    "p02_khe_trai"     => 1.0,
    "p03_khe_phai"     => 1.0,
    "p04_khe_duoi"     => 2.0,
    "p05_khe_giua"     => 2.0,
    "q01_loai_pchan"    => 0,
    "q02_lui_pchan"     => 50.0,
    "q03_day_pchan"     => 18.0,
    "q04_cao_pchan"     => 0.0,
    "r01_loai_pthoat"   => 0,
    "r02_cao_pthoat"    => 80.0,
    "r03_lui_pthoat"    => 20.0,
    "s01_ptc_vi_tri"    => 0,
    "s02_ptc_rong_trai" => 50.0,
    "s03_ptc_cao_trai"  => 0.0,
    "s04_ptc_rong_phai" => 50.0,
    "s05_ptc_cao_phai"  => 0.0,
    "s06_ptc_loai"      => 1,
    "s07_phao_mau_kinh" => 1,
    "s08_tru_kinh_phao19" => 3.0,
    "t01_op_hoi"        => 0,
    "t02_op_lung"       => 0,
    "t03_op_loai"       => 1,
    "t04_op_phu_chan"   => 1,
    "t05_op_phu_canh"   => 1,
    "t06_op_day_kinh"   => 5.0,
    "t07_op_vat_kinh"   => 2.0,
    "t08_op_vien_53"    => 2.0,
    "t09_op_dong_mau"   => 1,
    "t10_op_mau_kinh"   => "#EFECE4",
    "t11_op_mau_nhom"   => "#232528",
    "t12_op_kieu_kinh"  => 1,
    "t13_op_cao"        => 0.0,
    "k01_khoet_lo"      => "[]",
    "u01_loai_mod"      => 1,
    "u02_goc_kieu"      => 3,
    "u03_goc_sau_x"     => 600.0,
    "u04_goc_sau_y"     => 600.0,
    "u05_goc_huong"     => 1,
    "u06_tb_kieu"       => 2,
    "u07_tb_cao_duoi"   => 300.0,
    "u08_tb_cao_1"      => 595.0,
    "u09_tb_cao_2"      => 385.0,
    "u10_tb_thoang_hau" => 50.0,
    "u11_ruou_kieu"     => 1,
    "u12_ruou_cao_duoi" => 740.0,
    "u13_ruou_cao_o"    => 420.0,
    "u14_ruou_so_dot"   => 3,
    "u15_ruou_led"      => 1,
    "u16_ruou_loai_dot" => 1,
    "u17_goc_rong_canh" => 400.0,
    "u18_goc_banle"     => 1,
    "u19_goc_phao"      => 1,
    "u20_goc_rong_phao" => 50.0,
    "u21_goc_canh_pk"   => 1,
    "u22_tb_mo_duoi"    => 4,
    "u23_tb_tay_duoi"   => 0,
    "u24_tb_chieu_duoi" => 0,
    "u25_tb_mo_tren"    => 3,
    "u26_tb_tay_tren"   => 0,
    "u27_tb_chieu_tren" => 0,
    "u28_vat_so_canh"   => 1,
    "u29_vat_thu_canh"  => 3.0,
    "u30_treo_kieu"     => 1,
    "u31_treo_cach_noc" => 65.0,
    "u32_treo_cach_hoi" => 50.0,
    "u33_treo_rong"     => 40.0,
    "u34_treo_cao"      => 50.0,
    "u35_treo_hinh"     => 1,
    "u36_tb_tay_nang"   => 1,
    "u37_tb_blum_luc"   => 0,
    "u38_tb_ty_le_hf"   => 50.0,
    "u39_tb_goc_lat"    => 100.0,
    "n30_nk_ray_loai"   => 1,
    "n31_nk_khe_ray"    => 0.0,
    "n32_nk_ket_cau_day"=> 0,
    "n33_nk_dai_ray"    => 0.0,
    "n34_nk_day_thanh"  => 0.0,
    "n35_pk_custom_id"  => "",
    "n36_pk_custom_json"=> "",
    "n37_pk_ten"        => "",
    "n38_pk_kt"         => "",
    "n39_nk_blum_tipon" => 0,
    "n40_nk_blum_stab"  => 0,
    "n41_nk_legrabox_h" => 0,
    "n42_nk_cao_tim_lo" => 0.0,
    "n43_bl_hang"           => 1,
    "n44_hien_net_dut_canh" => 0,
    "n45_kinh_son_vien"     => 0,
    "n46_rong_son_vien"     => 55.0
  }.freeze

  ATTR_KEYS = DEFAULTS.keys.freeze
  STR_KEYS  = %w[
    a01_ten_module
    c01_mau_nhom_khung c02_mau_nhom_tay c03_mau_nhom_phao
    c04_mau_kinh_canh  c05_mau_kinh_phao c06_mau_go_canh
    c09_mau_thung_tu   c10_mau_son_vien
    w01_hang_go w02_be_mat_go w03_cot_van w04_ma_mau_go w05_bien_dang w07_tay_go
    t10_op_mau_kinh t11_op_mau_nhom k01_khoet_lo
    n35_pk_custom_id n36_pk_custom_json n37_pk_ten n38_pk_kt
  ].freeze

  # Thong so cho he ve Phao roi & Tam op roi (Component doc lap, ho tro dong bo Scale S)
  EXTRA_DEFAULTS = {
    "e01_ten"        => "Tam Op Roi 01",
    "e02_loai"       => 4,
    "e03_rong"       => 600.0,
    "e04_cao"        => 840.0,
    "e05_day"        => 18.0,
    "e06_huong"      => 2,
    "e07_vat_canh"   => 0,
    "e08_bien_dang"  => "3d_3d03",
    "e09_huong_soc"  => 1,
    "e10_he_nk"      => 3,
    "e11_vien_kinh"  => 5.0,
    "e12_day_kinh"   => 5.0,
    "e13_kieu_kinh"  => 1,
    "e14_kinh_alpha" => 100.0,
    "e15_mau_chinh"  => "#D7C3AA",
    "e16_mau_nhom"   => "#232528",
    "e17_mau_kinh"   => "#EFECE4",
    "e18_ma_mau"     => "PARC 02",
    "e19_vat_kinh"   => 2.0,
    "e20_tru_kinh"   => 3.0
  }.freeze

  EXTRA_KEYS     = EXTRA_DEFAULTS.keys.freeze
  EXTRA_STR_KEYS = %w[e01_ten e08_bien_dang e15_mau_chinh e16_mau_nhom e17_mau_kinh e18_ma_mau].freeze

  # Mat cat thanh nhom ban 53mm & 20mm (day 18mm, ha bac am kinh 2mm duoi vien: v=16 => y=2mm)
  PROFILE_53 = [
    [0.0, 0.0], [0.0, 18.0], [2.0, 18.0], [2.0, 16.0], [53.0, 16.0], [53.0, 11.0],
    [51.90, 10.63], [51.72, 10.57], [50.48, 10.03], [49.29, 9.39], [48.15, 8.66],
    [47.08, 7.83], [46.09, 6.91], [45.17, 5.92], [44.34, 4.85], [43.61, 3.71],
    [42.97, 2.52], [42.43, 1.28], [42.37, 1.10], [42.0, 0.0]
  ].freeze

  # Mat cat thanh nhom ban 20x20mm he moi (quet thuc te tu nhom_20_scan.txt):
  # - Day khung 20mm (v=0 mat sau .. v=20 mat truoc), rong 20mm (u=0 mep ngoai .. u=20 long canh)
  # - Vien truoc vat cheo 3.5 -> 5.0mm (go om kinh 3mm), ranh lua kinh sau 6mm (v=13..19mm)
  PROFILE_20 = [
    [0.0,  0.0], [0.0, 20.0], [3.5, 20.0], [5.0, 19.5],
    [5.0, 19.0], [2.0, 19.0], [2.0, 13.0], [20.0, 13.0], [20.0, 0.0]
  ].freeze

  # Mat cat dong cho He 53 tran vien: tuy chinh do day vien bo kinh rim_w (0..25mm, mac dinh 2mm)
  def profile_53_for(rim_w = 2.0)
    rim = [[rim_w.to_f, 0.0].max, 25.0].min
    tail = PROFILE_53[4..-1]
    if rim <= 0.1
      [[0.0, 0.0], [0.0, 16.0]] + tail
    else
      [[0.0, 0.0], [0.0, 18.0], [rim, 18.0], [rim, 16.0]] + tail
    end
  end

  # Mat cat dong cho He Bo vien (20x20 hoac Bo vien mo rong): tuy chinh do day vien bo kinh rim_w (2..40mm)
  # Tra ve [profile_2d, glass_inset_u, frame_w_eff, frame_d_eff] de tam kinh ben trong tu dong chay theo vien!
  def profile_bovien_for(rim_w = 5.0, frame_w_in = 20.0, frame_d_in = 20.0)
    rim = [[rim_w.to_f, 2.0].max, 40.0].min
    d   = [[frame_d_in.to_f, 16.0].max, 28.0].min
    pw  = [[frame_w_in.to_f, rim + 10.0].max, 70.0].min
    bev = [1.5, rim * 0.35].min
    if rim >= 5.0
      w_wall = [rim - 3.0, 2.0].max
      g_off  = w_wall + 1.0
    else
      w_wall = [rim * 0.45, 1.0].max
      g_off  = w_wall + (rim - w_wall) * 0.35
    end
    prof = [
      [0.0, 0.0], [0.0, d], [rim - bev, d], [rim, d - 0.5],
      [rim, d - 1.0], [w_wall, d - 1.0], [w_wall, d - 7.0], [pw, d - 7.0], [pw, 0.0]
    ]
    [prof, g_off, pw, d]
  end

  # Mat cat Nhom phao kinh rieng 19x19mm (quet thuc te tu nhom_phao_scan.txt):
  # - Day 19mm (v=0 mat sau .. v=19 mat truoc), ban rong 19mm (u=0 mep ngoai .. u=19 long phao)
  # - Vien truoc vat 0.6mm mep ngoai + mat phang 3.4mm + vat trong 1mm -> go om kinh 5mm
  # - Ranh lua kinh am sau 5.58mm (v=12.00..17.58mm => y=1.42..7.00mm), kinh thut 1.45mm sau vien
  PROFILE_PHAO_19 = [
    [0.00,  0.00], [0.00, 18.40], [0.60, 19.00], [4.00, 19.00],
    [5.00, 18.00], [5.00, 17.58], [4.57, 17.58], [4.17, 17.98],
    [3.75, 18.40], [1.20, 18.40], [0.60, 17.80], [0.60, 12.00],
    [19.00, 12.00], [19.00, 0.00]
  ].freeze

  # Mat cat Tay am C dong theo chieu cao cj_h va do day canh d_frame (18 / 20 / 21 / 23mm)
  def prof_c_for(cj_h, d_frame = 18.0)
    h = [cj_h.to_f, 10.0].max
    d = [d_frame.to_f, 10.0].max + 2.0
    [
      [0.0,  d - 2.0], [0.0,        d], [h,          d], [h,        0.0],
      [h - 5.0,  0.0], [h - 5.0,  2.0], [h - 2.0,  2.0], [h - 2.0, d - 2.0]
    ]
  end

  # Mat cat Tay am J dong theo chieu cao cj_h va do day khung d_frame (18mm cho CK53, 20mm cho CK20)
  def prof_j_for(cj_h, d_frame = 18.0)
    h = [cj_h.to_f, 10.0].max
    d = [d_frame.to_f, 10.0].max
    [
      [0.0,     0.0], [7.0,     0.0], [7.0,     2.0], [2.0, 2.0],
      [2.0, d - 2.0], [h,   d - 2.0], [h,         d], [0.0,   d]
    ]
  end

  CNC53_VERTS = [
    [19.78, 8.23, 1.19], [0.0, 21.89, 2.0], [0.0, 21.89, 0.0], [20.6, 7.66, 1.42],
    [21.31, 7.17, 1.81], [18.23, 9.29, 3.4], [30.89, 0.55, 9.37], [27.2, 3.1, 12.23],
    [31.32, 0.25, 9.78], [31.59, 0.07, 10.25], [31.69, 0.0, 10.77], [31.61, 0.05, 11.29],
    [31.36, 0.23, 11.78], [30.94, 0.52, 12.19], [30.4, 0.89, 12.52], [27.76, 2.72, 12.55],
    [29.77, 1.33, 12.72], [28.4, 2.27, 12.74], [29.08, 1.8, 12.8], [35.0, 0.25, 9.78],
    [35.0, 0.07, 10.25], [35.0, 2.27, 12.74], [35.0, 1.8, 12.8], [35.0, 1.33, 12.72],
    [35.0, 0.89, 12.52], [35.0, 21.89, 0.0], [35.0, 8.23, 1.19], [35.0, 7.66, 1.42],
    [35.0, 0.05, 11.29], [35.0, 0.23, 11.78], [35.0, 0.52, 12.19], [35.0, 0.0, 10.77],
    [35.0, 21.89, 2.0], [35.0, 2.72, 12.55], [35.0, 7.17, 1.81], [35.0, 3.1, 12.23],
    [35.0, 9.29, 3.4], [175.0, 21.89, 0.0], [210.0, 21.89, 2.0], [210.0, 21.89, 0.0],
    [175.0, 21.89, 2.0], [180.23, 1.33, 12.72], [175.0, 1.8, 12.8], [175.0, 1.33, 12.72],
    [180.92, 1.8, 12.8], [35.0, 0.55, 9.37], [178.39, 0.05, 11.29], [175.0, 0.0, 10.77],
    [178.31, 0.0, 10.77], [175.0, 0.05, 11.29], [179.6, 0.89, 12.52], [175.0, 0.89, 12.52],
    [175.0, 8.23, 1.19], [190.22, 8.23, 1.19], [179.11, 0.55, 9.37], [175.0, 7.17, 1.81],
    [188.7, 7.17, 1.81], [175.0, 0.55, 9.37], [178.68, 0.25, 9.78], [175.0, 0.25, 9.78],
    [175.0, 0.07, 10.25], [178.41, 0.07, 10.25], [175.0, 7.66, 1.42], [189.41, 7.66, 1.42],
    [175.0, 2.27, 12.74], [181.6, 2.27, 12.74], [182.24, 2.72, 12.55], [175.0, 3.1, 12.23],
    [175.0, 2.72, 12.55], [182.8, 3.1, 12.23], [179.06, 0.52, 12.19], [175.0, 0.52, 12.19],
    [191.77, 9.29, 3.4], [178.64, 0.23, 11.78], [175.0, 0.23, 11.78], [175.0, 9.29, 3.4]
  ].freeze

  CNC53_FACES = [
    [1, 2, 3], [2, 1, 4], [2, 4, 5], [2, 5, 6], [6, 5, 7], [6, 7, 8],
    [8, 7, 9], [8, 9, 10], [8, 10, 11], [8, 11, 12], [8, 12, 13], [8, 13, 14],
    [8, 14, 15], [8, 15, 16], [16, 15, 17], [16, 17, 18], [18, 17, 19], [20, 10, 9],
    [10, 20, 21], [19, 22, 18], [22, 19, 23], [15, 24, 17], [24, 15, 25], [26, 1, 3],
    [1, 26, 27], [27, 4, 1], [4, 27, 28], [29, 13, 12], [13, 29, 30], [14, 25, 15],
    [25, 14, 31], [32, 12, 11], [12, 32, 29], [30, 14, 13], [14, 30, 31], [2, 26, 3],
    [26, 2, 33], [18, 34, 16], [34, 18, 22], [28, 5, 4], [5, 28, 35], [16, 36, 8],
    [36, 16, 34], [8, 37, 6], [37, 8, 36], [6, 33, 2], [33, 6, 37], [38, 39, 40],
    [39, 38, 41], [42, 43, 44], [43, 42, 45], [46, 9, 7], [9, 46, 20], [47, 48, 49],
    [48, 47, 50], [51, 44, 52], [44, 51, 42], [40, 53, 38], [53, 40, 54], [17, 23, 19],
    [23, 17, 24], [55, 56, 57], [56, 55, 58], [59, 58, 55], [58, 59, 60], [35, 7, 5],
    [7, 35, 46], [49, 61, 62], [61, 49, 48], [54, 63, 53], [63, 54, 64], [45, 65, 43],
    [65, 45, 66], [64, 56, 63], [56, 64, 57], [67, 68, 69], [68, 67, 70], [62, 60, 59],
    [60, 62, 61], [71, 52, 72], [52, 71, 51], [21, 11, 10], [11, 21, 32], [39, 54, 40],
    [54, 39, 64], [64, 39, 57], [57, 39, 73], [57, 73, 55], [55, 73, 70], [55, 70, 59],
    [59, 70, 62], [62, 70, 49], [49, 70, 47], [47, 70, 74], [74, 70, 71], [71, 70, 51],
    [51, 70, 67], [51, 67, 42], [42, 67, 66], [42, 66, 45], [71, 75, 74], [75, 71, 72],
    [52, 24, 25], [24, 52, 44], [53, 28, 27], [28, 53, 63], [58, 20, 46], [20, 58, 60],
    [65, 34, 22], [34, 65, 69], [60, 21, 20], [21, 60, 61], [38, 27, 26], [27, 38, 53],
    [72, 25, 31], [25, 72, 52], [63, 35, 28], [35, 63, 56], [48, 29, 32], [29, 48, 50],
    [33, 38, 26], [38, 33, 41], [69, 36, 34], [36, 69, 68], [36, 76, 37], [76, 36, 68],
    [73, 41, 76], [41, 73, 39], [56, 46, 35], [46, 56, 58], [61, 32, 21], [32, 61, 48],
    [75, 31, 30], [31, 75, 72], [50, 30, 29], [30, 50, 75], [43, 22, 23], [22, 43, 65],
    [76, 33, 37], [33, 76, 41], [44, 23, 24], [23, 44, 43], [76, 70, 73], [70, 76, 68],
    [74, 50, 47], [50, 74, 75], [66, 69, 65], [69, 66, 67]
  ].freeze

  # Bang quy cach 8 ma Tay duong CNC ban 53 (chia giua khung nhom):
  # 0: Tu dong theo chieu dai canh lap tay
  # 1: 350->210 | 2: 450->250 | 3: 550->300 | 4: 650->350
  # 5: 750->400 | 6: 880->400 | 7: 1000->400 | 8: 2500->600
  CNC53_LEN_MAP = {
    1 => 210.0, 2 => 250.0, 3 => 300.0, 4 => 350.0,
    5 => 400.0, 6 => 400.0, 7 => 400.0, 8 => 600.0
  }.freeze

  def resolve_cnc53_length(loai_tay_cnc, edge_len)
    l = if loai_tay_cnc > 0 && CNC53_LEN_MAP.key?(loai_tay_cnc)
          CNC53_LEN_MAP[loai_tay_cnc]
        elsif edge_len <= 370.0
          210.0
        elsif edge_len <= 470.0
          250.0
        elsif edge_len <= 570.0
          300.0
        elsif edge_len <= 670.0
          350.0
        elsif edge_len <= 1050.0
          400.0
        else
          600.0
        end
    max_l = [edge_len - 16.0, 80.0].max
    [[l, max_l].min, 80.0].max
  end

  # Mat cat Tay nam vuong cho canh kinh 20x20 (quet thuc te tu tay_vuong_20_scan.txt):
  # - r = 0..8.0mm (an vao trong tu mep ngoai khung), d = 0..-20.0mm (nho ra truoc mat khung 20mm)
  # - Vach dung day 2mm, moi tren rong 8mm x 2mm, goc trong bo cong mem R6
  PROF_VUONG_20 = [
    [0.00,   0.00], [2.00,   0.00], [2.02, -13.63], [2.22, -14.42],
    [2.53, -15.18], [2.96, -15.88], [3.50, -16.50], [4.12, -17.03],
    [4.82, -17.46], [5.57, -17.78], [6.36, -17.98], [8.00, -18.00],
    [8.00, -20.00], [0.00, -20.00]
  ].freeze

  def add_square20_handle(parent_ents, tag, mat, h_edge, x0, w, h, start_off, tay_len)
    edge_len = (h_edge == :top || h_edge == :bottom) ? w : h
    return nil if edge_len < 60.0 || tay_len < 40.0
    s0 = [[start_off.to_f, 0.0].max, [edge_len - tay_len, 0.0].max].min
    s1 = [s0 + tay_len, edge_len].min
    return nil if (s1 - s0) < 20.0

    l1, l2 = [], []
    PROF_VUONG_20.each do |r, d|
      case h_edge
      when :bottom
        l1 << [(x0 + s0).mm, d.mm, r.mm]
        l2 << [(x0 + s1).mm, d.mm, r.mm]
      when :top
        l1 << [(x0 + s0).mm, d.mm, (h - r).mm]
        l2 << [(x0 + s1).mm, d.mm, (h - r).mm]
      when :right
        l1 << [(x0 + w - r).mm, d.mm, s0.mm]
        l2 << [(x0 + w - r).mm, d.mm, s1.mm]
      when :left
        l1 << [(x0 + r).mm, d.mm, s0.mm]
        l2 << [(x0 + r).mm, d.mm, s1.mm]
      end
    end

    grp = parent_ents.add_group
    grp.name = "Tay_Vuong_20_#{(s1 - s0).round}"
    grp.layer = tag
    loft_loops(grp.entities, l1, l2, mat, false, false)

    # Lam min phan cung cong R6 ben trong, giu sac net goc vuong ngoai
    grp.entities.grep(Sketchup::Edge).each do |e|
      fcs = e.faces
      next unless fcs.size == 2
      ang = fcs[0].normal.angle_between(fcs[1].normal)
      if ang < 28.degrees
        e.soft = true; e.smooth = true
      end
    end
    grp
  end

  def add_cnc53_handle(parent_ents, tag, mat, h_edge, x0, w, h, loai_tay_cnc, forced_start = nil, forced_len = nil, name_prefix = "Tay_Duong_CNC_53")
    edge_len = (h_edge == :top || h_edge == :bottom) ? w : h
    return nil if edge_len < 90.0
    tay_len = forced_len ? [[forced_len.to_f, [edge_len - 10.0, 80.0].max].min, 80.0].max : resolve_cnc53_length(loai_tay_cnc, edge_len)
    dx      = tay_len - 210.0

    # Neu co forced_start (VD: 100mm cach day cho canh > 1000mm), dat lech; nguoc lai chia giua khung nhom
    if forced_start
      off = [[forced_start.to_f, 0.0].max, [edge_len - tay_len, 0.0].max].min
      x_start = x0 + off
      z_start = off
    else
      x_start = x0 + (w - tay_len) / 2.0
      z_start = (h - tay_len) / 2.0
    end
    flip_w  = (h_edge == :top || h_edge == :left)

    pts = CNC53_VERTS.map do |vx, vy, vz|
      s = vx + (vx >= 175.0 ? dx : 0.0)
      d = vy - 21.89   # -21.89..0.0 (nho ra phia truoc vien khung nhom y=0)
      r = vz           # 0.0..12.80  (an vao phia trong canh tu mep ngoai)
      case h_edge
      when :bottom then Geom::Point3d.new((x_start + s).mm, d.mm, r.mm)
      when :top    then Geom::Point3d.new((x_start + s).mm, d.mm, (h - r).mm)
      when :right  then Geom::Point3d.new((x0 + w - r).mm,  d.mm, (z_start + s).mm)
      when :left   then Geom::Point3d.new((x0 + r).mm,      d.mm, (z_start + s).mm)
      end
    end

    grp = parent_ents.add_group
    grp.name = "#{name_prefix}_#{tay_len.round}"
    grp.layer = tag

    pm = Geom::PolygonMesh.new(pts.size, CNC53_FACES.size)
    pts.each { |pt| pm.add_point(pt) }
    CNC53_FACES.each do |a, b, c|
      pm.add_polygon(flip_w ? [a, c, b] : [a, b, c])
    end

    grp.entities.fill_from_mesh(pm, true, 0)
    paint_ents(grp.entities, mat)

    # Lam min mat phang (an duong chia tam giac) & bo cong mui tay nam, giu sac net goc vat >= 30 do
    grp.entities.grep(Sketchup::Edge).each do |e|
      fcs = e.faces
      next unless fcs.size == 2
      ang = fcs[0].normal.angle_between(fcs[1].normal)
      if ang < 0.5.degrees
        e.soft = true; e.smooth = true; e.hidden = true
      elsif ang < 30.degrees
        e.soft = true; e.smooth = true
      else
        e.soft = false; e.smooth = false
      end
    end
    grp
  end

  # ---------------- HELPERS VAT LIEU, TAG & HINH HOC ----------------
  def ensure_tags(model)
    tags = {}
    [
      "01_Thung_Tu", "02_Hau_Tu", "03_Phao_Chan", "03_Chan_Nhua",
      "04_Canh_Go", "04_Canh_Nhom", "04_Canh_Kinh", "04_Ky_Hieu_Chieu_Canh",
      "04_Tay_Nam_CNC", "04_Tay_Nam_CJ",
      "05_Ngan_Keo", "06_Ban_Le_CNC", "07_Phu_Kien_3D", "07_Thiet_Bi_3D", "08_Phao_Thoat_Canh", "08_Phao_Noc_Tu", "09_Op_Tu_TichHop", "09_Phao_Op_Roi",
      "10_Dim_Chi_Tiet", "10_Dim_Tong"
    ].each { |t| tags[t] = model.layers[t] || model.layers.add(t) }
    tags
  end

  # Thong so ky thuat chuan catalog hang ban le CNC (V51.3):
  # - 1: Blum CLIP top BLUMOTION 110° (71B3550 + De 173L6100): Chen O35 x 13mm, khoang K=21.5, vit 45 / 9.5mm
  # - 2: Hafele METALLA 310 SM 110° (311.04.500 + De 3D 311.71.500): Chen O35 x 12mm, khoang K=21.5, vit 48 / 6.0mm
  def resolve_hinge_brand_spec(cfg = nil)
    brand_i = (cfg && cfg["n43_bl_hang"].to_i == 2) ? 2 : 1
    if brand_i == 2
      {
        id: 2,
        brand: "Häfele",
        series: "METALLA 310 SM 110°",
        code: "311.04.500",
        plate_code: "311.71.500",
        cup_d: 35.0,
        cup_r: 17.5,
        cup_depth: 12.0,
        cup_k: 21.5,
        screw_pitch: 48.0,
        screw_half: 24.0,
        screw_offset: 6.0,
        pattern_label: "48 / 6.0",
        plate_y: 37.0,
        plate_pitch: 32.0
      }
    else
      {
        id: 1,
        brand: "Blum",
        series: "CLIP top BLUMOTION 110°",
        code: "71B3550",
        plate_code: "173L6100",
        cup_d: 35.0,
        cup_r: 17.5,
        cup_depth: 13.0,
        cup_k: 21.5,
        screw_pitch: 45.0,
        screw_half: 22.5,
        screw_offset: 9.5,
        pattern_label: "45 / 9.5",
        plate_y: 37.0,
        plate_pitch: 32.0
      }
    end
  end

  def ensure_mat(model, name, color, alpha = 1.0)
    mat = model.materials[name] || model.materials.add(name)
    mat.color = color
    mat.alpha = alpha
    mat
  end

  def apply_material_texture(mat, tex_filename, size_mm, tint_rgb = nil)
    return mat unless mat
    if tex_filename && !tex_filename.to_s.empty?
      tex_path = File.join(plugin_dir, tex_filename.to_s)
      if File.exist?(tex_path) && mat.respond_to?(:texture=)
        mat.texture = tex_path
        if mat.respond_to?(:texture) && mat.texture && mat.texture.respond_to?(:size=)
          mat.texture.size = [size_mm.to_f.mm, size_mm.to_f.mm]
        end
      end
    elsif mat.respond_to?(:texture=)
      mat.texture = nil
    end
    mat.color = tint_rgb if tint_rgb
    mat
  rescue
    mat.color = tint_rgb if tint_rgb && mat
    mat
  end

  def normalize_hex(hex_str, fallback = "#232528")
    s = hex_str.to_s.strip.upcase
    s = "#" + s unless s.start_with?("#")
    (s =~ /\A#[0-9A-F]{6}\z/) ? s : fallback
  end

  def hex_to_rgb(hex_str, fallback = "#232528")
    h = normalize_hex(hex_str, fallback)
    [h[1..2].to_i(16), h[3..4].to_i(16), h[5..6].to_i(16)]
  end

  def ensure_hex_mat(model, prefix, hex_str, alpha = 1.0, fallback = "#232528")
    h = normalize_hex(hex_str, fallback)
    a = [[alpha.to_f, 0.1].max, 1.0].min
    a_pct = (a * 100.0).round
    name = (a_pct < 100) ? "#{prefix}_#{h[1..6]}_A#{a_pct}" : "#{prefix}_#{h[1..6]}"
    ensure_mat(model, name, hex_to_rgb(h, fallback), a)
  end

  def ensure_materials(model, cfg = nil)
    cfg ||= DEFAULTS
    h_khung  = normalize_hex(cfg["c01_mau_nhom_khung"], "#232528")
    h_tay    = (cfg["c07_tay_dong_mau"].to_i == 1)  ? h_khung : normalize_hex(cfg["c02_mau_nhom_tay"], "#3E4248")
    h_phao_n = (cfg["c08_phao_dong_mau"].to_i == 1) ? h_khung : normalize_hex(cfg["c03_mau_nhom_phao"], "#232528")
    h_go     = normalize_hex(cfg["c06_mau_go_canh"], "#D7C3AA")

    # Kieu & mau kinh canh (tuong thich ca n04_mau_kinh cu lan n20_kieu_kinh / c04_mau_kinh_canh / n21_kinh_alpha moi)
    kieu_k   = cfg["n20_kieu_kinh"].to_i
    kieu_k   = (cfg["n04_mau_kinh"].to_i == 2 ? 3 : 1) if kieu_k <= 0
    alpha_in = cfg["n21_kinh_alpha"].to_f
    alpha_k  = if alpha_in >= 10.0 && alpha_in <= 100.0
                 (kieu_k == 1) ? 1.0 : (alpha_in / 100.0)
               else
                 case kieu_k
                 when 2 then 0.30
                 when 3 then 0.48
                 when 4 then 0.78
                 else 1.0
                 end
               end
    h_kinh_c = normalize_hex(cfg["c04_mau_kinh_canh"], (kieu_k == 1 ? "#EFECE4" : "#41555F"))
    mat_kinh_canh = ensure_hex_mat(model, "NB_Kinh", h_kinh_c, alpha_k, "#EFECE4")

    # Mau kinh cho Phao nhom kinh 19x19 (0: dong bo canh | 1: kinh son kin rieng | 2: kinh trong rieng)
    pmk = cfg["s07_phao_mau_kinh"].to_i
    h_kinh_p = normalize_hex(cfg["c05_mau_kinh_phao"], h_kinh_c)
    mat_kinh_phao = if pmk == 0
                      mat_kinh_canh
                    elsif pmk == 2
                      ensure_hex_mat(model, "NB_KinhPhao", h_kinh_p, 0.45, "#41555F")
                    else
                      ensure_hex_mat(model, "NB_KinhPhao", h_kinh_p, 1.0, "#EFECE4")
                    end

    lc_cur = cfg["n01_loai_canh"].to_i
    if lc_cur == 1 || lc_cur == 2
      brand_slug = cfg["w01_hang_go"].to_s.gsub(/[^a-zA-Z0-9]/, "")
      surf_slug  = cfg["w02_be_mat_go"].to_s.gsub(/[^a-zA-Z0-9]/, "")
      code_slug  = cfg["w04_ma_mau_go"].to_s.gsub(/[^a-zA-Z0-9]/, "")
      brand_slug = "AnCuong" if brand_slug.empty?
      surf_slug  = "Acrylic" if surf_slug.empty?
      prefix_go  = code_slug.empty? ? "NB_GoCN_#{brand_slug}_#{surf_slug}" : "NB_GoCN_#{brand_slug}_#{surf_slug}_#{code_slug}"
      mat_go_canh = ensure_hex_mat(model, prefix_go, h_go, 1.0, "#D7C3AA")
    else
      mat_go_canh = ensure_hex_mat(model, "NB_GoTN", h_go, 1.0, "#D7C3AA")
    end

    # V51.3: Vat lieu & mau thung tu (1: Go CN tron | 2: Inox 304 van caro | 3: Go CN van go) — Match texture 3D + mau hex!
    vl_thung = cfg["m15_vl_thung"].to_i
    vl_thung = 1 unless [1, 2, 3].include?(vl_thung)
    fb_thung = (vl_thung == 2) ? "#D4DCE4" : (vl_thung == 3 ? "#D7C3AA" : "#F2F0EB")
    h_thung  = normalize_hex(cfg["c09_mau_thung_tu"], fb_thung)
    rgb_t    = hex_to_rgb(h_thung, fb_thung)
    rgb_h    = rgb_t.map { |c| [c - 12, 0].max }
    if vl_thung == 2
      mat_thung = ensure_hex_mat(model, "NB_Thung_InoxCaro", h_thung, 1.0, "#D4DCE4")
      apply_material_texture(mat_thung, "tex_inox_caro.png", 64.0, rgb_t)
      mat_hau   = ensure_hex_mat(model, "NB_Hau_InoxCaro", h_thung, 1.0, "#D4DCE4")
      apply_material_texture(mat_hau, "tex_inox_caro.png", 64.0, rgb_h)
    elsif vl_thung == 3
      mat_thung = ensure_hex_mat(model, "NB_Thung_GoVan", h_thung, 1.0, "#D7C3AA")
      apply_material_texture(mat_thung, "tex_go_thung.png", 280.0, rgb_t)
      mat_hau   = ensure_hex_mat(model, "NB_Hau_GoVan", h_thung, 1.0, "#D7C3AA")
      apply_material_texture(mat_hau, "tex_go_thung.png", 280.0, rgb_h)
    elsif h_thung == "#F2F0EB"
      mat_thung = ensure_mat(model, "NB_Thung_Tu", [242, 240, 235], 1.0)
      apply_material_texture(mat_thung, nil, 100.0, [242, 240, 235])
      mat_hau   = ensure_mat(model, "NB_Hau_Tu",   [228, 226, 220], 1.0)
      apply_material_texture(mat_hau, nil, 100.0, [228, 226, 220])
    else
      mat_thung = ensure_hex_mat(model, "NB_Thung_Go", h_thung, 1.0, "#F2F0EB")
      apply_material_texture(mat_thung, nil, 100.0, rgb_t)
      mat_hau   = ensure_mat(model, "NB_Hau_Go_#{h_thung[1..6]}", rgb_h, 1.0)
      apply_material_texture(mat_hau, nil, 100.0, rgb_h)
    end

    h_sv = normalize_hex(cfg["c10_mau_son_vien"], "#1C1F24")
    mat_son_vien = ensure_hex_mat(model, "NB_KinhSonVien", h_sv, 1.0, "#1C1F24")

    {
      thung:         mat_thung,
      hau:           mat_hau,
      phao_go:       mat_go_canh,
      phao_nhom:     ensure_mat(model, "NB_Phao_Nhom_Inox",  [165, 170, 175], 1.0),
      phao_pvc:      ensure_mat(model, "NB_Phao_Nhua_PVC",   [75, 78, 82],    1.0),
      chan_nhua:     ensure_mat(model, "NB_Chan_Nhua_Den",   [30, 30, 32],    1.0),
      canh:          mat_go_canh,
      nhom:          ensure_hex_mat(model, "NB_Nhom",     h_khung,  1.0, "#232528"),
      nhom_phao:     ensure_hex_mat(model, "NB_PhaoNhom", h_phao_n, 1.0, "#232528"),
      cup_cnc:       ensure_mat(model, "NB_Long_Chen_CNC",   [165, 42, 42],   1.0),
      cnc_tay:       ensure_hex_mat(model, "NB_Tay",      h_tay,    1.0, "#3E4248"),
      cj_tay:        ensure_hex_mat(model, "NB_Tay",      h_tay,    1.0, "#3E4248"),
      kinh_canh:     mat_kinh_canh,
      kinh_son_vien: mat_son_vien,
      net_dut_canh:  ensure_mat(model, "NB_NetDut_ChieuCanh", [29, 78, 216], 1.0),
      kinh_phao:     mat_kinh_phao,
      op_nhom:       (cfg["t09_op_dong_mau"].to_i == 1) ? ensure_hex_mat(model, "NB_Nhom", h_khung, 1.0, "#232528") : ensure_hex_mat(model, "NB_OpNhom", normalize_hex(cfg["t11_op_mau_nhom"], "#232528"), 1.0, "#232528"),
      op_kinh:       begin
                       if cfg["t09_op_dong_mau"].to_i == 1
                         mat_kinh_canh
                       else
                         ok_type = cfg["t12_op_kieu_kinh"].to_i
                         ok_a = (ok_type == 2 ? 0.30 : (ok_type == 3 ? 0.48 : (ok_type == 4 ? 0.78 : 1.0)))
                         ensure_hex_mat(model, "NB_OpKinh", normalize_hex(cfg["t10_op_mau_kinh"], "#EFECE4"), ok_a, "#EFECE4")
                       end
                     end,
      keo:           ensure_mat(model, "NB_Ngan_Keo",        [230, 225, 215], 1.0),
      pk_inox:       ensure_mat(model, "NB_PK_Inox304",      [185, 192, 198], 1.0),
      pk_nhom:       ensure_mat(model, "NB_PK_HopNhom",      [75, 78, 84],    1.0),
      tb_kinh:       ensure_mat(model, "NB_TB_KinhDen",      [22, 25, 30],    1.0),
      tb_kinh_mo:    ensure_mat(model, "NB_TB_KinhCuaLo",    [16, 20, 26],    0.38),
      tb_khoang:     ensure_mat(model, "NB_TB_KhoangLo",     [42, 46, 52],    1.0),
      tb_tft:        ensure_mat(model, "NB_TB_ManHinhTFT",   [34, 88, 128],   1.0),
      tb_inox:       ensure_mat(model, "NB_TB_Inox",         [195, 200, 206], 1.0),
      led_am:        ensure_mat(model, "NB_LED_VangAm",      [255, 226, 152], 1.0),
      dot_kinh:      ensure_mat(model, "NB_Dot_Kinh_8mm",    [182, 214, 222], 0.36),
      khoet_lo:      ensure_mat(model, "NB_Khoet_Lo_CNC",    [214, 92, 62],   1.0),
      lien_ket:      ensure_mat(model, "NB_Lo_LienKet_D55",  [36, 132, 198],  1.0),
      bas_treo:      ensure_mat(model, "NB_Bas_Treo_Tu",     [130, 138, 148], 1.0),
      blum_cam:      ensure_mat(model, "NB_Blum_Cam",        [242, 101, 34],  1.0),
      blum_orion:    ensure_mat(model, "NB_Blum_OrionGrey",  [76, 80, 86],    1.0),
      blum_steel:    ensure_mat(model, "NB_Blum_ThepKem",    [198, 204, 210], 1.0)
    }
  end

  def paint_ents(ents, mat)
    return unless mat
    ents.grep(Sketchup::Face).each { |f| f.material = mat; f.back_material = mat }
  end

  # V51.3: Lop son vien mo 4 canh vat moi 45 do sat mat sau tam kinh (cho kinh ho/trong suot che khung nhom & chen ban le)
  def add_glass_painted_border_3d(parent_ents, tag, mat_sv, gx0, gx1, y_back, gz0, gz1, border_w)
    gw = gx1 - gx0
    gh = gz1 - gz0
    return nil if gw < 24.0 || gh < 24.0
    bw = [[border_w.to_f, 5.0].max, [(gw - 8.0) * 0.48, (gh - 8.0) * 0.48].min].min
    return nil if bw < 3.0

    grp = parent_ents.add_group
    grp.name  = "Vien_Son_Kinh"
    grp.layer = tag
    ge  = grp.entities
    y0  = y_back - 0.45
    thk = 0.40

    # 4 dai hinh thang ghep moi 45 do (Duoi, Tren, Trai, Phai) — khong chong mat, khong Z-fighting!
    strips = [
      [[gx0, gz0], [gx1, gz0], [gx1 - bw, gz0 + bw], [gx0 + bw, gz0 + bw]],
      [[gx0 + bw, gz1 - bw], [gx1 - bw, gz1 - bw], [gx1, gz1], [gx0, gz1]],
      [[gx0, gz0], [gx0 + bw, gz0 + bw], [gx0 + bw, gz1 - bw], [gx0, gz1]],
      [[gx1 - bw, gz0 + bw], [gx1, gz0], [gx1, gz1], [gx1 - bw, gz1 - bw]]
    ]
    strips.each do |quad|
      pts = quad.map { |qx, qz| [qx.mm, y0.mm, qz.mm] }
      f = ge.add_face(pts)
      if f
        f.reverse! if f.normal.y < 0
        f.pushpull(thk.mm)
      end
    end
    paint_ents(ge, mat_sv) if mat_sv
    grp
  end

  # V51.3: Ky hieu net dut chieu mo canh 3D tren Tag rieng 04_Ky_Hieu_Chieu_Canh:
  # - :left    (Mo trai, ban le trai) -> Mui ten "<" huong SANG TRAI (dinh ben trai, 2 canh ve ben phai)
  # - :right   (Mo phai, ban le phai) -> Mui ten ">" huong SANG PHAI (dinh ben phai, 2 canh ve ben trai)
  # - :lift_up (Canh lat, ban le tren)-> Mui ten "^" huong LEN TREN
  # - :drawer  (Ngan keo)             -> Dau "X" 2 duong cheo net dut
  def add_door_swing_3d_overlay(parent_ents, tag, mat_line, swing_sym, x0, x1, y_front, z0, z1)
    dw = x1 - x0
    dh = z1 - z0
    return nil if dw < 50.0 || dh < 40.0

    pad = [[dw * 0.04, dh * 0.04].min, 6.0].max
    pad = [pad, 14.0].min
    xa = x0 + pad; xb = x1 - pad
    za = z0 + pad; zb = z1 - pad
    xm = (xa + xb) * 0.5
    zm = (za + zb) * 0.5
    y_sym = y_front - 0.8

    segs = case swing_sym
           when :left
             # Mui ten huong sang TRAI (<): dinh o mep trai (xa, zm)
             [[[xb, zb], [xa, zm]], [[xa, zm], [xb, za]]]
           when :right
             # Mui ten huong sang PHAI (>): dinh o mep phai (xb, zm)
             [[[xa, zb], [xb, zm]], [[xb, zm], [xa, za]]]
           when :lift_up
             # Mui ten huong LEN TREN (^): dinh o mep tren (xm, zb)
             [[[xa, za], [xm, zb]], [[xm, zb], [xb, za]]]
           else
             # Ngan keo: Dau X (2 duong cheo)
             [[[xa, za], [xb, zb]], [[xa, zb], [xb, za]]]
           end

    grp = parent_ents.add_group
    grp.name  = "KyHieu_ChieuMo_Canh"
    grp.layer = tag
    grp.material = mat_line if mat_line
    grp.casts_shadows    = false if grp.respond_to?(:casts_shadows=)
    grp.receives_shadows = false if grp.respond_to?(:receives_shadows=)
    ge = grp.entities

    dash = [[dw, dh].min * 0.09, 32.0].min
    dash = [dash, 14.0].max
    gap  = dash * 0.55
    step = dash + gap

    segs.each do |p0, p1|
      dx = p1[0] - p0[0]
      dz = p1[1] - p0[1]
      len = Math.hypot(dx, dz)
      next if len < 5.0
      ux = dx / len
      uz = dz / len
      d  = 0.0
      while d < len - 1.0
        d_end = [d + dash, len].min
        e = ge.add_line(
          [(p0[0] + ux * d).mm,     y_sym.mm, (p0[1] + uz * d).mm],
          [(p0[0] + ux * d_end).mm, y_sym.mm, (p0[1] + uz * d_end).mm]
        )
        if e
          e.layer = tag
          e.material = mat_line if mat_line
        end
        d += step
      end
    end
    grp
  end

  # Gan du lieu boc tach khoi luong (BOM) chuan len tung tam kinh de xuat Excel / cat kinh sau nay
  def tag_glass_bom(grp, hang_muc, khung_w, khung_h, tru_kinh, kinh_w, kinh_h, kinh_d, mat)
    return unless grp && grp.valid?
    grp.set_attribute(DICT_BOM, "loai",          "kinh")
    grp.set_attribute(DICT_BOM, "hang_muc",      hang_muc.to_s)
    grp.set_attribute(DICT_BOM, "khung_rong_mm", khung_w.to_f.round(1))
    grp.set_attribute(DICT_BOM, "khung_cao_mm",  khung_h.to_f.round(1))
    grp.set_attribute(DICT_BOM, "tru_kinh_mm",   tru_kinh.to_f.round(1))
    grp.set_attribute(DICT_BOM, "kinh_rong_mm",  kinh_w.to_f.round(1))
    grp.set_attribute(DICT_BOM, "kinh_cao_mm",   kinh_h.to_f.round(1))
    grp.set_attribute(DICT_BOM, "kinh_day_mm",   kinh_d.to_f.round(1))
    grp.set_attribute(DICT_BOM, "dien_tich_m2",  ((kinh_w.to_f * kinh_h.to_f) / 1_000_000.0).round(4))
    grp.set_attribute(DICT_BOM, "vat_lieu",      mat ? mat.name.to_s : "")
    grp
  end

  # Quet de quy toan bo tam kinh trong ban ve / vung chon -> tra ve mang Hash BOM san sang xuat CSV/Excel
  def collect_glass_bom(entities = nil, parent_name = "")
    entities ||= Sketchup.active_model.active_entities
    list = []
    entities.each do |ent|
      if ent.is_a?(Sketchup::ComponentInstance)
        mod_name = ent.name.to_s.empty? ? ent.definition.name.to_s : ent.name.to_s
        list.concat(collect_glass_bom(ent.definition.entities, mod_name))
      elsif ent.is_a?(Sketchup::Group)
        if ent.get_attribute(DICT_BOM, "loai") == "kinh"
          list << {
            "module"        => parent_name,
            "ten"           => ent.name.to_s,
            "hang_muc"      => ent.get_attribute(DICT_BOM, "hang_muc").to_s,
            "khung_rong_mm" => ent.get_attribute(DICT_BOM, "khung_rong_mm").to_f,
            "khung_cao_mm"  => ent.get_attribute(DICT_BOM, "khung_cao_mm").to_f,
            "tru_kinh_mm"   => ent.get_attribute(DICT_BOM, "tru_kinh_mm").to_f,
            "kinh_rong_mm"  => ent.get_attribute(DICT_BOM, "kinh_rong_mm").to_f,
            "kinh_cao_mm"   => ent.get_attribute(DICT_BOM, "kinh_cao_mm").to_f,
            "kinh_day_mm"   => ent.get_attribute(DICT_BOM, "kinh_day_mm").to_f,
            "dien_tich_m2"  => ent.get_attribute(DICT_BOM, "dien_tich_m2").to_f,
            "vat_lieu"      => ent.get_attribute(DICT_BOM, "vat_lieu").to_s
          }
        else
          list.concat(collect_glass_bom(ent.entities, parent_name))
        end
      end
    end
    list
  end

  def add_box(parent_ents, name, tag, mat, x, y, z, lx, ly, lz)
    return nil if lx <= 0.1 || ly <= 0.1 || lz <= 0.1
    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag
    ents = grp.entities
    f = ents.add_face([
      [x.mm, y.mm, z.mm],
      [(x + lx).mm, y.mm, z.mm],
      [(x + lx).mm, (y + ly).mm, z.mm],
      [x.mm, (y + ly).mm, z.mm]
    ])
    if f
      f.reverse! if f.normal.z < 0
      f.pushpull(lz.mm)
      paint_ents(ents, mat)
    end
    grp
  end

  def loft_loops(ents, loop1, loop2, mat, hide_cap1 = false, hide_cap2 = false)
    n = loop1.length
    n.times do |i|
      j = (i + 1) % n
      ents.add_face([loop1[i], loop1[j], loop2[j], loop2[i]]) rescue nil
    end
    f1 = (ents.add_face(loop1) rescue nil)
    f2 = (ents.add_face(loop2) rescue nil)
    if hide_cap1 && f1; f1.edges.each { |e| e.hidden = true }; f1.erase!; end
    if hide_cap2 && f2; f2.edges.each { |e| e.hidden = true }; f2.erase!; end
    paint_ents(ents, mat)
  end

  # ---------------- 1. TAM HOI LIEN KHOI (CO KHAU GOC TREN & KHAU NGAN KEO) ----------------
  def add_side_panel(parent_ents, name, tag, mat, x0, day_van, y0, depth, z0, z1, kt_h, kt_d, nk_notches)
    return if depth <= 1.0 || (z1 - z0) <= 1.0
    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag
    ents = grp.entities

    y_back = y0 + depth
    pts = []
    pts << [y_back, z0]
    pts << [y_back, z1]

    if kt_h > 0.5 && kt_d > 0.5 && kt_d < (depth - 5.0)
      z_kt = [z1 - kt_h, z0 + 5.0].max
      pts << [y0 + kt_d, z1]
      pts << [y0 + kt_d, z_kt]
      pts << [y0, z_kt]
    else
      pts << [y0, z1]
    end

    z_upper_lim = (kt_h > 0.5 && kt_d > 0.5) ? (z1 - kt_h - 1.0) : (z1 - 1.0)
    nk_notches.sort_by { |nb, _nt, _nd| -nb }.each do |nb, nt, nd|
      next if nd <= 0.5 || nd >= (depth - 5.0)
      next if nb <= z0 + 1.0 || nt >= z_upper_lim
      pts << [y0, nt]
      pts << [y0 + nd, nt]
      pts << [y0 + nd, nb]
      pts << [y0, nb]
    end

    pts << [y0, z0]

    clean_pts = []
    pts.each do |py, pz|
      if clean_pts.empty? || (clean_pts.last[0] - py).abs > 0.05 || (clean_pts.last[1] - pz).abs > 0.05
        clean_pts << [py, pz]
      end
    end

    pts3d = clean_pts.map { |py, pz| [x0.mm, py.mm, pz.mm] }
    f = ents.add_face(pts3d)
    if f
      f.reverse! if f.normal.x < 0
      f.pushpull(day_van.mm)
      paint_ents(ents, mat)
    end
    grp
  end

  # ---------------- 2. CHAN NHUA, LO DE BAN LE, GIO PHU KIEN, PHAO GIAT CAP ----------------

  # Khoi 3D Chan nhua tang chinh that V2 (86 x 52 x 95mm, 542 dinh / 1100 tam giac:
  # de xoay co khe rang cua 14mm + lo truc tam xuyen than 1..95mm + 4 lo vit + tai do tam hoi 22mm)
  CHAN_NHUA_VERTS = [
    [50.0, 29.46, 95.0], [49.17, 28.83, 1.0], [50.0, 29.46, 1.0], [49.17, 28.83, 95.0], [48.54, 28.0, 1.0],
    [48.14, 27.04, 95.0], [48.14, 27.04, 1.0], [48.54, 28.0, 95.0], [48.54, 24.0, 1.0], [49.17, 23.17, 95.0],
    [49.17, 23.17, 1.0], [48.54, 24.0, 95.0], [50.0, 22.54, 95.0], [50.96, 22.14, 1.0], [50.0, 22.54, 1.0],
    [50.96, 22.14, 95.0], [53.04, 22.14, 95.0], [54.0, 22.54, 1.0], [53.04, 22.14, 1.0], [54.0, 22.54, 95.0],
    [54.83, 23.17, 1.0], [54.83, 23.17, 95.0], [57.99, 15.62, 1.0], [60.47, 17.53, 0.0], [57.99, 15.62, 0.0],
    [60.47, 17.53, 1.0], [48.0, 26.0, 1.0], [48.14, 24.96, 95.0], [48.14, 24.96, 1.0], [48.0, 26.0, 95.0],
    [52.0, 22.0, 95.0], [52.0, 22.0, 1.0], [55.46, 28.0, 95.0], [55.86, 27.04, 1.0], [55.86, 27.04, 95.0],
    [55.46, 28.0, 1.0], [55.1, 14.43, 1.0], [56.19, 14.88, 0.0], [55.1, 14.43, 0.0], [56.19, 14.88, 1.0],
    [48.9, 14.43, 1.0], [52.0, 14.02, 0.0], [48.9, 14.43, 0.0], [52.0, 14.02, 1.0], [61.66, 19.07, 1.0],
    [61.66, 19.07, 0.0], [55.46, 24.0, 95.0], [55.46, 24.0, 1.0], [54.83, 28.83, 95.0], [54.0, 29.46, 1.0],
    [54.83, 28.83, 1.0], [54.0, 29.46, 95.0], [53.04, 29.86, 95.0], [52.0, 30.0, 1.0], [53.04, 29.86, 1.0],
    [52.0, 30.0, 95.0], [55.86, 24.96, 95.0], [55.86, 24.96, 1.0], [53.93, 14.27, 1.0], [53.93, 14.27, 0.0],
    [56.0, 26.0, 95.0], [56.0, 26.0, 1.0], [50.96, 29.86, 95.0], [50.96, 29.86, 1.0], [62.38, 20.01, 1.0],
    [62.38, 20.01, 0.0], [29.48, 39.0, 0.0], [39.32, 31.67, 0.0], [27.11, 33.28, 0.0], [33.25, 43.91, 0.0],
    [39.88, 33.0, 0.0], [40.75, 34.14, 0.0], [43.86, 14.75, 14.0], [42.1, 16.1, 0.0], [43.86, 14.75, 0.0],
    [42.1, 16.1, 14.0], [64.12, 19.0, 0.0], [70.75, 8.09, 0.0], [63.25, 17.86, 0.0], [64.68, 20.33, 0.0],
    [76.89, 18.72, 0.0], [74.52, 13.0, 0.0], [39.03, 21.05, 14.0], [39.88, 19.0, 0.0], [39.88, 19.0, 14.0],
    [39.03, 21.05, 0.0], [39.32, 31.67, 14.0], [27.11, 33.28, 14.0], [38.48, 29.62, 0.0], [38.48, 29.62, 14.0],
    [26.08, 25.41, 14.0], [38.29, 23.81, 0.0], [26.08, 25.41, 0.0], [38.29, 23.81, 14.0], [38.0, 26.0, 0.0],
    [38.0, 26.0, 14.0], [26.89, 32.73, 14.0], [26.0, 26.0, 14.0], [33.62, 44.38, 14.0], [40.75, 34.14, 14.0],
    [33.25, 43.91, 14.0], [39.0, 48.52, 14.0], [39.55, 48.74, 14.0], [42.1, 35.9, 14.0], [45.0, 38.12, 14.0],
    [47.05, 38.97, 14.0], [34.09, 7.25, 14.0], [34.09, 7.25, 0.0], [42.1, 35.9, 0.0], [29.26, 13.55, 0.0],
    [29.26, 13.55, 14.0], [45.0, 38.12, 0.0], [47.05, 38.97, 0.0], [39.55, 48.74, 0.0], [39.0, 3.48, 0.0],
    [44.72, 1.11, 0.0], [45.0, 13.88, 0.0], [46.33, 13.32, 0.0], [59.28, 50.89, 0.0], [59.0, 38.12, 0.0],
    [57.67, 38.68, 0.0], [60.14, 37.25, 0.0], [65.0, 48.52, 0.0], [69.91, 44.75, 0.0], [48.9, 37.57, 1.0],
    [47.81, 37.12, 1.0], [50.07, 37.73, 1.0], [52.0, 37.98, 1.0], [55.1, 37.57, 1.0], [56.9, 36.83, 1.0],
    [57.99, 36.38, 1.0], [58.93, 35.66, 1.0], [60.47, 34.47, 1.0], [62.38, 31.99, 1.0], [63.12, 30.19, 1.0],
    [62.83, 21.1, 1.0], [63.57, 22.9, 1.0], [63.57, 29.1, 1.0], [63.98, 26.0, 1.0], [63.73, 27.93, 1.0],
    [40.43, 29.1, 1.0], [40.27, 24.07, 1.0], [40.02, 26.0, 1.0], [40.43, 22.9, 1.0], [41.17, 30.9, 1.0],
    [40.88, 21.81, 1.0], [41.62, 20.01, 1.0], [41.62, 31.99, 1.0], [42.34, 32.93, 1.0], [43.53, 17.53, 1.0],
    [43.53, 34.47, 1.0], [45.07, 16.34, 1.0], [46.01, 36.38, 1.0], [46.01, 15.62, 1.0], [47.1, 15.17, 1.0],
    [47.1, 15.17, 0.0], [46.01, 15.62, 0.0], [74.74, 38.45, 0.0], [65.52, 29.62, 0.0], [64.97, 30.95, 0.0],
    [65.71, 28.19, 0.0], [77.92, 26.59, 0.0], [77.11, 32.73, 0.0], [40.43, 29.1, 0.0], [40.02, 26.0, 0.0],
    [43.53, 34.47, 0.0], [42.34, 32.93, 0.0], [40.88, 21.81, 0.0], [41.62, 20.01, 0.0], [52.0, 37.98, 0.0],
    [55.1, 37.57, 0.0], [56.9, 36.83, 0.0], [46.01, 36.38, 0.0], [47.81, 37.12, 0.0], [50.07, 37.73, 0.0],
    [45.07, 16.34, 0.0], [43.53, 17.53, 0.0], [41.62, 31.99, 0.0], [41.17, 30.9, 0.0], [40.27, 24.07, 0.0],
    [40.43, 22.9, 0.0], [48.9, 37.57, 0.0], [26.89, 19.27, 0.0], [38.48, 22.38, 0.0], [63.57, 29.1, 0.0],
    [63.12, 30.19, 0.0], [63.73, 27.93, 0.0], [58.93, 35.66, 0.0], [60.47, 34.47, 0.0], [57.99, 36.38, 0.0],
    [62.38, 31.99, 0.0], [54.19, 12.29, 0.0], [58.73, 0.89, 0.0], [52.59, 0.08, 0.0], [55.62, 12.48, 0.0],
    [56.95, 13.03, 0.0], [64.45, 3.26, 0.0], [63.98, 26.0, 0.0], [45.27, 51.11, 0.0], [51.41, 51.92, 0.0],
    [48.38, 39.52, 0.0], [49.81, 39.71, 0.0], [63.57, 22.9, 0.0], [62.83, 21.1, 0.0], [69.91, 44.75, 14.0],
    [61.9, 35.9, 14.0], [60.14, 37.25, 14.0], [64.12, 33.0, 14.0], [64.97, 30.95, 14.0], [74.74, 38.45, 14.0],
    [70.38, 44.38, 14.0], [74.52, 39.0, 14.0], [61.9, 35.9, 0.0], [52.0, 40.0, 14.0], [55.62, 39.52, 0.0],
    [52.0, 40.0, 0.0], [55.62, 39.52, 14.0], [64.12, 33.0, 0.0], [57.67, 38.68, 14.0], [77.92, 26.59, 14.0],
    [66.0, 26.0, 14.0], [65.71, 28.19, 14.0], [76.89, 18.72, 14.0], [77.11, 19.27, 14.0], [78.0, 26.0, 14.0],
    [65.52, 22.38, 14.0], [64.68, 20.33, 14.0], [49.81, 39.71, 14.0], [51.41, 51.92, 14.0], [59.28, 50.89, 14.0],
    [65.52, 22.38, 0.0], [52.0, 52.0, 14.0], [58.73, 51.11, 14.0], [66.0, 26.0, 0.0], [61.9, 16.1, 14.0],
    [59.0, 13.88, 0.0], [61.9, 16.1, 0.0], [59.0, 13.88, 14.0], [56.95, 13.03, 14.0], [64.45, 3.26, 14.0],
    [63.25, 17.86, 14.0], [70.75, 8.09, 14.0], [65.0, 3.48, 14.0], [70.38, 7.62, 14.0], [48.38, 12.48, 0.0],
    [52.0, 12.0, 0.0], [52.0, 12.0, 14.0], [48.38, 12.48, 14.0], [54.19, 12.29, 14.0], [52.59, 0.08, 14.0],
    [46.33, 13.32, 14.0], [45.27, 0.89, 14.0], [44.72, 1.11, 14.0], [52.0, 0.0, 14.0], [29.48, 13.0, 14.0],
    [33.62, 7.62, 14.0], [65.0, 3.48, 19.0], [58.73, 0.89, 19.0], [70.38, 7.62, 19.0], [26.0, 26.0, 19.0],
    [26.89, 19.27, 19.0], [77.11, 19.27, 19.0], [78.0, 26.0, 19.0], [29.48, 13.0, 19.0], [33.62, 7.62, 19.0],
    [77.11, 32.73, 19.0], [39.0, 3.48, 19.0], [52.0, 0.0, 19.0], [26.89, 32.73, 19.0], [74.52, 39.0, 19.0],
    [70.38, 44.38, 19.0], [74.52, 13.0, 19.0], [29.48, 39.0, 19.0], [32.0, 26.0, 19.0], [32.68, 20.82, 19.0],
    [34.68, 16.0, 19.0], [37.86, 11.86, 19.0], [42.0, 8.68, 19.0], [45.27, 0.89, 19.0], [46.82, 6.68, 19.0],
    [52.0, 6.0, 19.0], [57.18, 6.68, 19.0], [62.0, 8.68, 19.0], [66.14, 11.86, 19.0], [69.32, 16.0, 19.0],
    [71.32, 20.82, 19.0], [72.0, 26.0, 19.0], [33.62, 44.38, 19.0], [32.68, 31.18, 19.0], [34.68, 36.0, 19.0],
    [39.0, 48.52, 19.0], [37.86, 40.14, 19.0], [42.0, 43.32, 19.0], [45.27, 51.11, 19.0], [46.82, 45.32, 19.0],
    [52.0, 52.0, 19.0], [52.0, 46.0, 19.0], [57.18, 45.32, 19.0], [58.73, 51.11, 19.0], [62.0, 43.32, 19.0],
    [65.0, 48.52, 19.0], [66.14, 40.14, 19.0], [69.32, 36.0, 19.0], [71.32, 31.18, 19.0], [75.53, 43.26, 75.0],
    [75.5, 43.0, 95.0], [75.5, 43.0, 75.0], [75.53, 43.26, 95.0], [76.24, 42.03, 95.0], [76.5, 42.0, 75.0],
    [76.24, 42.03, 75.0], [76.5, 42.0, 95.0], [76.0, 42.13, 95.0], [76.0, 42.13, 75.0], [75.79, 43.71, 75.0],
    [75.63, 43.5, 95.0], [75.63, 43.5, 75.0], [75.79, 43.71, 95.0], [76.24, 43.97, 95.0], [76.0, 43.87, 75.0],
    [76.24, 43.97, 75.0], [76.0, 43.87, 95.0], [75.63, 42.5, 75.0], [75.79, 42.29, 95.0], [75.79, 42.29, 75.0],
    [75.63, 42.5, 95.0], [76.76, 43.97, 95.0], [76.5, 44.0, 75.0], [76.76, 43.97, 75.0], [76.5, 44.0, 95.0],
    [75.53, 42.74, 95.0], [75.53, 42.74, 75.0], [77.37, 43.5, 95.0], [77.47, 43.26, 75.0], [77.47, 43.26, 95.0],
    [77.37, 43.5, 75.0], [77.0, 42.13, 95.0], [77.21, 42.29, 75.0], [77.0, 42.13, 75.0], [77.21, 42.29, 95.0],
    [77.21, 43.71, 95.0], [77.21, 43.71, 75.0], [77.5, 43.0, 95.0], [77.47, 42.74, 75.0], [77.47, 42.74, 95.0],
    [77.5, 43.0, 75.0], [76.76, 42.03, 95.0], [76.76, 42.03, 75.0], [77.0, 43.87, 95.0], [77.0, 43.87, 75.0],
    [26.79, 42.29, 95.0], [27.0, 42.13, 75.0], [26.79, 42.29, 75.0], [27.0, 42.13, 95.0], [28.47, 42.74, 95.0],
    [28.37, 42.5, 75.0], [28.37, 42.5, 95.0], [28.47, 42.74, 75.0], [28.0, 43.87, 95.0], [27.76, 43.97, 75.0],
    [28.0, 43.87, 75.0], [27.76, 43.97, 95.0], [27.84, 9.94, 95.0], [27.58, 10.0, 75.0], [27.84, 9.94, 75.0],
    [27.58, 10.0, 95.0], [26.6, 8.57, 75.0], [26.74, 8.35, 95.0], [26.74, 8.35, 75.0], [26.6, 8.57, 95.0],
    [27.16, 8.06, 95.0], [27.42, 8.0, 75.0], [27.16, 8.06, 75.0], [27.42, 8.0, 95.0], [26.68, 9.57, 75.0],
    [26.56, 9.34, 95.0], [26.56, 9.34, 75.0], [26.68, 9.57, 95.0], [27.0, 43.87, 95.0], [26.79, 43.71, 75.0],
    [27.0, 43.87, 75.0], [26.79, 43.71, 95.0], [28.47, 43.26, 95.0], [28.5, 43.0, 75.0], [28.5, 43.0, 95.0],
    [28.47, 43.26, 75.0], [27.5, 44.0, 75.0], [27.5, 44.0, 95.0], [77.37, 42.5, 75.0], [77.37, 42.5, 95.0],
    [27.24, 43.97, 75.0], [27.24, 43.97, 95.0], [27.76, 42.03, 95.0], [28.0, 42.13, 75.0], [27.76, 42.03, 75.0],
    [28.0, 42.13, 95.0], [27.24, 42.03, 75.0], [27.24, 42.03, 95.0], [27.93, 8.1, 95.0], [28.15, 8.24, 75.0],
    [27.93, 8.1, 75.0], [28.15, 8.24, 95.0], [26.5, 9.08, 75.0], [26.52, 8.82, 95.0], [26.52, 8.82, 75.0],
    [26.5, 9.08, 95.0], [77.47, 8.76, 95.0], [77.38, 8.52, 75.0], [77.38, 8.52, 95.0], [77.47, 8.76, 75.0],
    [77.19, 9.72, 95.0], [77.35, 9.52, 75.0], [77.35, 9.52, 95.0], [77.19, 9.72, 75.0], [77.22, 8.31, 75.0],
    [77.22, 8.31, 95.0], [26.5, 43.0, 75.0], [26.53, 42.74, 95.0], [26.53, 42.74, 75.0], [26.5, 43.0, 95.0],
    [28.26, 9.65, 95.0], [28.07, 9.82, 75.0], [28.26, 9.65, 75.0], [28.07, 9.82, 95.0], [26.93, 8.18, 75.0],
    [26.93, 8.18, 95.0], [76.52, 8.0, 95.0], [76.78, 8.04, 75.0], [76.52, 8.0, 75.0], [76.78, 8.04, 95.0],
    [28.32, 42.43, 95.0], [28.21, 42.29, 75.0], [28.21, 42.29, 95.0], [28.32, 42.43, 75.0], [26.63, 42.5, 75.0],
    [26.63, 42.5, 95.0], [28.32, 8.43, 95.0], [28.32, 8.43, 75.0], [75.98, 9.85, 95.0], [75.78, 9.69, 75.0],
    [75.98, 9.85, 75.0], [75.78, 9.69, 95.0], [77.02, 8.15, 75.0], [77.02, 8.15, 95.0], [27.5, 42.0, 75.0],
    [27.5, 42.0, 95.0], [28.21, 43.71, 95.0], [28.37, 43.5, 75.0], [28.37, 43.5, 95.0], [28.21, 43.71, 75.0],
    [27.07, 9.9, 95.0], [26.85, 9.76, 75.0], [27.07, 9.9, 75.0], [26.85, 9.76, 95.0], [76.26, 8.03, 95.0],
    [76.26, 8.03, 75.0], [27.68, 8.02, 75.0], [27.68, 8.02, 95.0], [28.44, 8.66, 95.0], [28.44, 8.66, 75.0],
    [26.63, 43.5, 95.0], [26.63, 43.5, 75.0], [27.5, 9.99, 75.0], [27.32, 9.98, 75.0], [27.32, 9.98, 95.0],
    [27.5, 9.99, 95.0], [28.5, 8.92, 95.0], [28.5, 8.92, 75.0], [28.49, 9.0, 95.0], [28.49, 9.0, 75.0],
    [28.48, 9.18, 95.0], [28.48, 9.18, 75.0], [26.53, 43.26, 75.0], [26.53, 43.26, 95.0], [28.4, 9.43, 75.0],
    [28.4, 9.43, 95.0], [75.53, 9.24, 75.0], [75.5, 8.98, 95.0], [75.5, 8.98, 75.0], [75.53, 9.24, 95.0],
    [86.0, 52.0, 75.0], [86.0, 0.0, 95.0], [86.0, 0.0, 75.0], [86.0, 52.0, 95.0], [75.62, 9.48, 75.0],
    [75.62, 9.48, 95.0], [22.0, 0.0, 95.0], [0.0, 9.0, 91.0], [22.0, 0.0, 75.0], [0.0, 9.0, 95.0],
    [0.0, 43.0, 91.0], [22.0, 52.0, 95.0], [22.0, 52.0, 75.0], [0.0, 43.0, 95.0], [76.48, 10.0, 95.0],
    [76.22, 9.96, 75.0], [76.48, 10.0, 75.0], [76.22, 9.96, 95.0], [76.98, 9.88, 95.0], [76.74, 9.97, 75.0],
    [76.98, 9.88, 75.0], [76.74, 9.97, 95.0], [76.02, 8.12, 95.0], [76.02, 8.12, 75.0], [77.5, 9.02, 95.0],
    [77.5, 9.02, 75.0], [75.54, 8.72, 95.0], [75.54, 8.72, 75.0], [77.46, 9.28, 95.0], [77.46, 9.28, 75.0],
    [75.64, 8.48, 95.0], [75.64, 8.48, 75.0], [75.81, 8.28, 95.0], [75.68, 9.57, 95.0], [75.81, 8.28, 75.0],
    [75.68, 9.57, 75.0], [46.82, 45.32, 75.0], [42.0, 43.32, 75.0], [37.86, 40.14, 75.0], [34.68, 36.0, 75.0],
    [32.68, 31.18, 75.0], [32.0, 26.0, 75.0], [35.69, 37.32, 75.0], [52.0, 46.0, 75.0], [57.18, 45.32, 75.0],
    [62.0, 43.32, 75.0], [66.14, 40.14, 75.0], [69.32, 36.0, 75.0], [71.32, 31.18, 75.0], [72.0, 26.0, 75.0],
    [46.82, 6.68, 75.0], [42.0, 8.68, 75.0], [37.86, 11.86, 75.0], [34.68, 16.0, 75.0], [32.68, 20.82, 75.0],
    [52.0, 6.0, 75.0], [57.18, 6.68, 75.0], [62.0, 8.68, 75.0], [66.14, 11.86, 75.0], [68.31, 14.68, 75.0],
    [69.32, 16.0, 75.0], [71.32, 20.82, 75.0]
  ].freeze

  CHAN_NHUA_FACES = [
    [1, 2, 3], [2, 1, 4], [5, 6, 7], [6, 5, 8], [9, 10, 11], [10, 9, 12], [2, 8, 5], [8, 2, 4],
    [13, 14, 15], [14, 13, 16], [17, 18, 19], [18, 17, 20], [20, 21, 18], [21, 20, 22], [23, 24, 25], [24, 23, 26],
    [27, 28, 29], [28, 27, 30], [31, 19, 32], [19, 31, 17], [33, 34, 35], [34, 33, 36], [37, 38, 39], [38, 37, 40],
    [40, 25, 38], [25, 40, 23], [41, 42, 43], [42, 41, 44], [7, 30, 27], [30, 7, 6], [29, 12, 9], [12, 29, 28],
    [45, 24, 26], [24, 45, 46], [47, 21, 22], [21, 47, 48], [49, 50, 51], [50, 49, 52], [53, 54, 55], [54, 53, 56],
    [57, 48, 47], [48, 57, 58], [59, 39, 60], [39, 59, 37], [61, 58, 57], [58, 61, 62], [35, 62, 61], [62, 35, 34],
    [63, 3, 64], [3, 63, 1], [10, 15, 11], [15, 10, 13], [56, 64, 54], [64, 56, 63], [44, 60, 42], [60, 44, 59],
    [16, 32, 14], [32, 16, 31], [65, 46, 45], [46, 65, 66], [49, 36, 33], [36, 49, 51], [52, 55, 50], [55, 52, 53],
    [67, 68, 69], [68, 67, 70], [68, 70, 71], [71, 70, 72], [73, 74, 75], [74, 73, 76], [77, 78, 79], [78, 77, 80],
    [78, 80, 81], [78, 81, 82], [83, 84, 85], [84, 83, 86], [87, 69, 68], [69, 87, 88], [87, 89, 90], [89, 87, 68],
    [91, 92, 93], [92, 91, 94], [85, 74, 76], [74, 85, 84], [90, 95, 96], [95, 90, 89], [88, 90, 96], [90, 88, 87],
    [97, 91, 98], [91, 97, 94], [94, 97, 88], [94, 88, 96], [99, 100, 101], [100, 99, 102], [100, 102, 103], [100, 103, 104],
    [104, 103, 105], [105, 103, 106], [107, 75, 108], [75, 107, 73], [104, 72, 100], [72, 104, 109], [83, 110, 86], [110, 83, 111],
    [70, 100, 72], [100, 70, 101], [96, 92, 94], [92, 96, 95], [104, 112, 109], [112, 104, 105], [105, 113, 112], [113, 105, 106],
    [103, 113, 106], [113, 103, 114], [75, 115, 108], [115, 75, 116], [116, 75, 117], [116, 117, 118], [119, 120, 121], [120, 119, 122],
    [122, 119, 123], [122, 123, 124], [125, 27, 126], [27, 125, 7], [7, 125, 5], [5, 125, 2], [2, 125, 127], [2, 127, 3],
    [3, 127, 64], [64, 127, 128], [64, 128, 54], [54, 128, 55], [55, 128, 129], [55, 129, 50], [50, 129, 51], [51, 129, 36],
    [36, 129, 130], [36, 130, 34], [34, 130, 62], [62, 130, 40], [40, 130, 23], [23, 130, 131], [23, 131, 132], [23, 132, 26],
    [26, 132, 133], [26, 133, 45], [45, 133, 134], [45, 134, 65], [65, 134, 135], [65, 135, 136], [136, 135, 137], [137, 135, 138],
    [137, 138, 139], [139, 138, 140], [141, 142, 143], [142, 141, 144], [144, 141, 145], [144, 145, 146], [146, 145, 147], [147, 145, 148],
    [147, 148, 149], [147, 149, 150], [150, 149, 151], [150, 151, 152], [152, 151, 153], [152, 153, 154], [154, 153, 126], [154, 126, 155],
    [155, 126, 27], [155, 27, 41], [41, 27, 29], [41, 29, 9], [41, 9, 11], [41, 11, 44], [44, 11, 15], [44, 15, 14],
    [44, 14, 32], [44, 32, 19], [44, 19, 59], [59, 19, 18], [59, 18, 37], [37, 18, 21], [37, 21, 48], [37, 48, 40],
    [40, 48, 58], [40, 58, 62], [155, 43, 156], [43, 155, 41], [154, 156, 157], [156, 154, 155], [158, 159, 160], [159, 158, 161],
    [161, 158, 162], [162, 158, 163], [164, 143, 165], [143, 164, 141], [166, 149, 167], [149, 166, 151], [168, 147, 169], [147, 168, 146],
    [129, 170, 171], [170, 129, 128], [130, 171, 172], [171, 130, 129], [126, 173, 174], [173, 126, 153], [128, 175, 170], [175, 128, 127],
    [152, 157, 176], [157, 152, 154], [150, 176, 177], [176, 150, 152], [178, 145, 179], [145, 178, 148], [167, 148, 178], [148, 167, 149],
    [180, 144, 181], [144, 180, 142], [181, 146, 168], [146, 181, 144], [153, 166, 173], [166, 153, 151], [127, 182, 175], [182, 127, 125],
    [92, 183, 93], [183, 92, 110], [110, 92, 184], [110, 184, 86], [125, 174, 182], [174, 125, 126], [165, 142, 180], [142, 165, 143],
    [169, 150, 177], [150, 169, 147], [179, 141, 164], [141, 179, 145], [135, 185, 138], [185, 135, 186], [138, 187, 140], [187, 138, 185],
    [133, 188, 189], [188, 133, 132], [132, 190, 188], [190, 132, 131], [134, 186, 135], [186, 134, 191], [133, 191, 134], [191, 133, 189],
    [131, 172, 190], [172, 131, 130], [192, 193, 194], [193, 192, 195], [193, 195, 196], [193, 196, 197], [140, 198, 139], [198, 140, 187],
    [199, 113, 114], [113, 199, 200], [113, 200, 201], [201, 200, 202], [139, 203, 137], [203, 139, 198], [137, 204, 136], [204, 137, 203],
    [136, 66, 65], [66, 136, 204], [205, 206, 207], [206, 205, 208], [208, 205, 209], [209, 205, 210], [210, 205, 211], [210, 211, 212],
    [207, 213, 122], [213, 207, 206], [214, 215, 216], [215, 214, 217], [213, 208, 218], [208, 213, 206], [209, 158, 160], [158, 209, 210],
    [217, 121, 215], [121, 217, 219], [220, 221, 222], [221, 220, 223], [223, 220, 224], [224, 220, 225], [226, 223, 227], [223, 226, 221],
    [200, 228, 202], [228, 200, 229], [230, 121, 219], [121, 230, 119], [205, 122, 124], [122, 205, 207], [218, 209, 160], [209, 218, 208],
    [228, 216, 202], [216, 228, 214], [227, 81, 80], [81, 227, 223], [231, 227, 80], [227, 231, 226], [229, 214, 228], [214, 229, 232],
    [214, 232, 233], [214, 233, 217], [217, 233, 219], [219, 233, 230], [161, 221, 234], [221, 161, 222], [234, 226, 231], [226, 234, 221],
    [235, 236, 237], [236, 235, 238], [238, 196, 236], [196, 238, 239], [196, 240, 197], [240, 196, 239], [79, 235, 237], [235, 79, 241],
    [241, 78, 242], [78, 241, 79], [220, 161, 162], [161, 220, 222], [238, 240, 239], [240, 238, 235], [240, 235, 241], [240, 241, 242],
    [240, 242, 243], [243, 242, 244], [89, 92, 95], [92, 89, 184], [184, 89, 68], [184, 68, 86], [86, 68, 84], [84, 68, 71],
    [84, 71, 165], [165, 71, 72], [165, 72, 164], [164, 72, 179], [179, 72, 109], [179, 109, 178], [178, 109, 167], [167, 109, 112],
    [167, 112, 166], [166, 112, 173], [173, 112, 113], [173, 113, 174], [174, 113, 201], [174, 201, 182], [182, 201, 202], [182, 202, 175],
    [175, 202, 216], [175, 216, 170], [170, 216, 215], [170, 215, 171], [171, 215, 172], [172, 215, 121], [172, 121, 190], [190, 121, 120],
    [190, 120, 188], [188, 120, 189], [189, 120, 122], [189, 122, 213], [189, 213, 191], [191, 213, 218], [191, 218, 186], [186, 218, 185],
    [185, 218, 187], [187, 218, 198], [84, 181, 74], [181, 84, 165], [181, 180, 165], [74, 181, 168], [74, 168, 169], [74, 169, 177],
    [74, 177, 75], [75, 177, 176], [75, 176, 117], [117, 176, 118], [118, 176, 157], [118, 157, 156], [118, 156, 245], [245, 156, 43],
    [245, 43, 246], [246, 43, 42], [246, 42, 192], [192, 42, 60], [192, 60, 39], [192, 39, 195], [195, 39, 38], [195, 38, 196],
    [196, 38, 25], [196, 25, 236], [236, 25, 24], [236, 24, 237], [237, 24, 46], [237, 46, 66], [237, 66, 79], [79, 66, 204],
    [79, 204, 203], [79, 203, 77], [77, 203, 198], [77, 198, 218], [77, 218, 160], [77, 160, 80], [80, 160, 231], [231, 160, 159],
    [231, 159, 161], [231, 161, 234], [247, 245, 246], [245, 247, 248], [249, 194, 250], [194, 249, 192], [249, 246, 192], [246, 249, 247],
    [248, 118, 245], [118, 248, 251], [251, 252, 253], [252, 251, 254], [254, 251, 248], [254, 248, 247], [254, 247, 249], [254, 249, 250],
    [118, 253, 116], [253, 118, 251], [83, 255, 111], [255, 83, 256], [256, 83, 107], [107, 83, 85], [107, 85, 76], [107, 76, 73],
    [257, 240, 243], [240, 193, 197], [193, 240, 258], [258, 240, 257], [259, 243, 244], [243, 259, 257], [260, 183, 261], [183, 260, 91],
    [91, 260, 98], [93, 183, 91], [225, 262, 224], [262, 225, 263], [264, 256, 265], [256, 264, 255], [163, 220, 162], [220, 263, 225],
    [263, 220, 266], [266, 220, 163], [267, 108, 115], [108, 267, 107], [107, 267, 256], [256, 267, 265], [258, 194, 193], [194, 258, 250],
    [250, 258, 254], [254, 258, 268], [269, 98, 260], [98, 269, 97], [211, 270, 212], [270, 211, 271], [81, 272, 82], [272, 81, 223],
    [272, 223, 262], [262, 223, 224], [158, 266, 163], [266, 158, 210], [266, 210, 270], [270, 210, 212], [82, 242, 78], [242, 259, 244],
    [259, 242, 272], [272, 242, 82], [261, 269, 260], [269, 261, 264], [269, 264, 273], [273, 264, 265], [273, 265, 274], [274, 265, 275],
    [275, 265, 276], [276, 265, 267], [276, 267, 277], [277, 267, 278], [278, 267, 279], [278, 279, 280], [280, 279, 268], [280, 268, 281],
    [281, 268, 258], [281, 258, 282], [282, 258, 283], [283, 258, 257], [283, 257, 284], [284, 257, 259], [284, 259, 285], [285, 259, 286],
    [286, 259, 272], [286, 272, 287], [274, 288, 273], [288, 274, 289], [288, 289, 290], [288, 290, 291], [291, 290, 292], [291, 292, 293],
    [291, 293, 294], [294, 293, 295], [294, 295, 296], [296, 295, 297], [296, 297, 298], [296, 298, 299], [299, 298, 300], [299, 300, 301],
    [301, 300, 302], [301, 302, 271], [271, 302, 303], [271, 303, 304], [271, 304, 270], [270, 304, 287], [270, 287, 272], [270, 272, 262],
    [270, 262, 266], [266, 262, 263], [261, 255, 264], [255, 261, 111], [111, 261, 110], [110, 261, 183], [301, 124, 123], [124, 301, 205],
    [205, 301, 211], [211, 301, 271], [268, 252, 254], [252, 268, 279], [279, 253, 252], [253, 115, 116], [115, 253, 267], [267, 253, 279],
    [294, 200, 199], [200, 294, 229], [229, 294, 232], [232, 294, 296], [299, 230, 233], [230, 123, 119], [123, 230, 301], [301, 230, 299],
    [296, 233, 232], [233, 296, 299], [291, 103, 102], [103, 199, 114], [199, 103, 294], [294, 103, 291], [273, 97, 269], [97, 273, 88],
    [88, 273, 69], [69, 273, 67], [288, 67, 273], [67, 288, 101], [101, 288, 99], [70, 67, 101], [288, 102, 99], [102, 288, 291],
    [305, 306, 307], [306, 305, 308], [309, 310, 311], [310, 309, 312], [313, 311, 314], [311, 313, 309], [315, 316, 317], [316, 315, 318],
    [319, 320, 321], [320, 319, 322], [323, 324, 325], [324, 323, 326], [327, 328, 329], [328, 327, 330], [307, 331, 332], [331, 307, 306],
    [322, 315, 320], [315, 322, 318], [330, 321, 328], [321, 330, 319], [333, 334, 335], [334, 333, 336], [337, 338, 339], [338, 337, 340],
    [324, 314, 325], [314, 324, 313], [317, 308, 305], [308, 317, 316], [341, 336, 333], [336, 341, 342], [343, 344, 345], [344, 343, 346],
    [347, 339, 348], [339, 347, 337], [332, 326, 323], [326, 332, 331], [349, 329, 350], [329, 349, 327], [351, 352, 353], [352, 351, 354],
    [355, 356, 357], [356, 355, 358], [359, 360, 361], [360, 359, 362], [363, 364, 365], [364, 363, 366], [367, 368, 369], [368, 367, 370],
    [312, 348, 310], [348, 312, 347], [371, 372, 373], [372, 371, 374], [375, 376, 377], [376, 375, 378], [379, 380, 381], [380, 379, 382],
    [383, 384, 385], [384, 383, 386], [362, 387, 360], [387, 362, 388], [345, 389, 390], [389, 345, 344], [388, 391, 387], [391, 388, 392],
    [393, 394, 395], [394, 393, 396], [354, 397, 352], [397, 354, 398], [399, 400, 401], [400, 399, 402], [403, 404, 405], [404, 403, 406],
    [407, 408, 409], [408, 407, 410], [411, 412, 413], [412, 411, 414], [409, 415, 416], [415, 409, 408], [417, 418, 419], [418, 417, 420],
    [421, 422, 423], [422, 421, 424], [368, 425, 369], [425, 368, 426], [427, 428, 429], [428, 427, 430], [431, 432, 433], [432, 431, 434],
    [434, 431, 357], [434, 357, 356], [435, 351, 353], [351, 435, 436], [437, 400, 402], [400, 437, 438], [396, 432, 394], [432, 396, 433],
    [439, 440, 441], [440, 439, 442], [430, 443, 428], [443, 430, 444], [419, 436, 435], [436, 419, 418], [398, 445, 397], [445, 398, 446],
    [447, 448, 449], [448, 447, 450], [335, 346, 343], [346, 335, 334], [426, 373, 425], [373, 426, 371], [451, 452, 453], [452, 451, 454],
    [405, 370, 367], [370, 405, 404], [424, 365, 422], [365, 424, 363], [455, 429, 456], [429, 455, 427], [374, 457, 372], [457, 374, 458],
    [444, 415, 443], [415, 444, 416], [447, 361, 450], [361, 447, 359], [459, 438, 437], [438, 459, 460], [380, 461, 462], [461, 380, 382],
    [390, 338, 340], [338, 390, 389], [449, 386, 383], [386, 449, 448], [366, 463, 364], [463, 366, 464], [464, 366, 465], [465, 466, 366],
    [446, 395, 445], [395, 446, 393], [458, 401, 457], [401, 458, 399], [467, 460, 459], [460, 467, 468], [341, 350, 342], [350, 341, 349],
    [469, 468, 467], [468, 469, 470], [470, 469, 471], [470, 471, 472], [377, 406, 403], [406, 377, 376], [385, 358, 355], [358, 385, 384],
    [473, 420, 417], [420, 473, 474], [392, 381, 391], [381, 392, 379], [421, 475, 476], [475, 421, 423], [462, 474, 473], [474, 462, 461],
    [465, 453, 464], [453, 465, 451], [476, 472, 471], [472, 476, 475], [452, 378, 375], [378, 452, 454], [477, 478, 479], [478, 477, 480],
    [481, 482, 483], [482, 481, 484], [485, 480, 477], [480, 485, 486], [487, 488, 489], [488, 487, 490], [491, 492, 493], [492, 491, 494],
    [495, 496, 497], [496, 495, 498], [498, 441, 496], [441, 498, 439], [499, 500, 501], [500, 499, 502], [503, 456, 504], [456, 503, 455],
    [505, 410, 407], [410, 505, 506], [479, 507, 508], [507, 479, 478], [509, 506, 505], [506, 509, 510], [494, 488, 490], [488, 494, 491],
    [413, 510, 509], [510, 413, 412], [482, 489, 483], [489, 482, 487], [508, 511, 512], [511, 508, 507], [406, 418, 420], [418, 406, 376],
    [418, 376, 436], [436, 376, 378], [436, 378, 351], [351, 378, 454], [351, 454, 354], [354, 454, 451], [354, 451, 398], [398, 451, 465],
    [398, 465, 446], [446, 465, 466], [446, 466, 366], [446, 366, 393], [393, 366, 363], [393, 363, 396], [396, 363, 424], [396, 424, 433],
    [433, 424, 421], [433, 421, 431], [431, 421, 476], [431, 476, 357], [357, 476, 355], [355, 476, 471], [355, 471, 385], [385, 471, 469],
    [385, 469, 467], [487, 494, 490], [494, 487, 492], [492, 487, 404], [404, 487, 370], [370, 487, 368], [368, 487, 426], [426, 487, 371],
    [371, 487, 374], [374, 487, 482], [492, 404, 406], [492, 406, 420], [374, 482, 458], [458, 482, 399], [399, 482, 402], [402, 482, 437],
    [437, 482, 459], [459, 482, 467], [467, 482, 13], [467, 13, 10], [467, 10, 385], [385, 10, 12], [385, 12, 28], [385, 28, 30],
    [13, 482, 16], [16, 482, 31], [31, 482, 17], [17, 482, 20], [20, 482, 22], [22, 482, 47], [47, 482, 513], [47, 513, 57],
    [57, 513, 61], [61, 513, 511], [61, 511, 507], [61, 507, 478], [61, 478, 306], [513, 482, 503], [503, 482, 455], [455, 482, 427],
    [427, 482, 430], [430, 482, 444], [444, 482, 416], [416, 482, 409], [409, 482, 407], [407, 482, 505], [505, 482, 343], [492, 392, 484],
    [392, 492, 379], [379, 492, 382], [382, 492, 461], [461, 492, 474], [474, 492, 420], [484, 392, 388], [484, 388, 362], [484, 362, 359],
    [484, 359, 447], [484, 447, 449], [484, 449, 383], [484, 383, 385], [484, 385, 1], [1, 385, 4], [4, 385, 8], [8, 385, 6],
    [6, 385, 30], [484, 1, 63], [484, 63, 56], [484, 56, 53], [484, 53, 52], [484, 52, 49], [484, 49, 33], [484, 33, 318],
    [318, 33, 35], [318, 35, 61], [318, 61, 316], [316, 61, 308], [308, 61, 306], [484, 318, 322], [484, 322, 319], [484, 319, 330],
    [484, 330, 327], [484, 327, 349], [484, 349, 341], [484, 341, 333], [484, 333, 335], [484, 335, 343], [484, 343, 482], [478, 331, 306],
    [331, 478, 480], [331, 480, 486], [331, 486, 326], [326, 486, 514], [326, 514, 324], [324, 514, 442], [324, 442, 439], [324, 439, 313],
    [313, 439, 498], [313, 498, 309], [309, 498, 495], [309, 495, 312], [312, 495, 502], [312, 502, 347], [347, 502, 499], [347, 499, 337],
    [337, 499, 411], [337, 411, 340], [340, 411, 413], [340, 413, 390], [390, 413, 509], [390, 509, 345], [345, 509, 505], [345, 505, 343],
    [492, 481, 493], [481, 492, 484], [493, 488, 491], [488, 493, 489], [513, 504, 515], [504, 513, 503], [512, 513, 515], [513, 512, 511],
    [516, 486, 485], [486, 516, 514], [514, 516, 440], [514, 440, 442], [419, 403, 417], [403, 419, 377], [377, 419, 435], [377, 435, 375],
    [375, 435, 353], [375, 353, 452], [452, 353, 352], [452, 352, 453], [453, 352, 397], [453, 397, 464], [464, 397, 445], [464, 445, 463],
    [463, 445, 395], [463, 395, 364], [364, 395, 365], [365, 395, 394], [365, 394, 422], [422, 394, 432], [422, 432, 423], [423, 432, 434],
    [423, 434, 475], [475, 434, 356], [475, 356, 358], [475, 358, 472], [472, 358, 384], [472, 384, 470], [470, 384, 468], [332, 479, 307],
    [479, 332, 477], [477, 332, 485], [485, 332, 323], [485, 323, 516], [516, 323, 325], [516, 325, 440], [440, 325, 441], [441, 325, 314],
    [441, 314, 496], [496, 314, 311], [496, 311, 497], [497, 311, 310], [497, 310, 500], [500, 310, 348], [500, 348, 501], [501, 348, 339],
    [501, 339, 414], [414, 339, 338], [414, 338, 412], [412, 338, 389], [412, 389, 510], [510, 389, 344], [510, 344, 506], [506, 344, 346],
    [493, 417, 489], [417, 493, 473], [473, 493, 462], [462, 493, 380], [380, 493, 381], [381, 493, 391], [391, 493, 481], [391, 481, 387],
    [387, 481, 360], [360, 481, 361], [361, 481, 450], [450, 481, 448], [448, 481, 386], [386, 481, 384], [384, 481, 517], [384, 517, 518],
    [384, 518, 519], [384, 519, 520], [384, 520, 521], [384, 521, 522], [520, 523, 519], [517, 481, 524], [524, 481, 525], [525, 481, 526],
    [526, 481, 527], [527, 481, 315], [527, 315, 528], [528, 315, 317], [528, 317, 305], [528, 305, 529], [529, 305, 530], [530, 305, 307],
    [315, 481, 320], [320, 481, 321], [321, 481, 328], [328, 481, 329], [329, 481, 350], [350, 481, 342], [342, 481, 336], [336, 481, 334],
    [334, 481, 346], [489, 372, 483], [372, 489, 373], [373, 489, 425], [425, 489, 369], [369, 489, 367], [367, 489, 405], [405, 489, 403],
    [403, 489, 417], [483, 372, 457], [483, 457, 401], [483, 401, 400], [483, 400, 438], [483, 438, 460], [483, 460, 468], [483, 468, 531],
    [531, 468, 532], [532, 468, 533], [533, 468, 534], [534, 468, 535], [535, 468, 384], [535, 384, 522], [483, 531, 536], [483, 536, 537],
    [483, 537, 538], [483, 538, 539], [483, 539, 515], [515, 539, 540], [515, 540, 541], [515, 512, 541], [512, 541, 508], [508, 541, 542],
    [508, 542, 530], [508, 530, 479], [479, 530, 307], [483, 515, 504], [483, 504, 456], [483, 456, 429], [483, 429, 428], [483, 428, 443],
    [483, 443, 415], [483, 415, 408], [483, 408, 410], [483, 410, 506], [483, 506, 346], [483, 346, 481], [411, 501, 414], [501, 411, 499],
    [502, 497, 500], [497, 502, 495], [539, 283, 284], [283, 539, 538], [285, 542, 541], [542, 285, 286], [304, 528, 529], [528, 304, 303],
    [525, 300, 298], [300, 525, 526], [302, 528, 303], [528, 302, 527], [522, 289, 274], [289, 522, 521], [521, 290, 289], [290, 521, 520],
    [518, 295, 293], [295, 518, 517], [520, 292, 290], [292, 520, 523], [292, 523, 519], [304, 530, 287], [530, 304, 529], [535, 276, 534],
    [276, 535, 275], [534, 277, 533], [277, 534, 276], [517, 297, 295], [297, 517, 524], [532, 277, 278], [277, 532, 533], [531, 278, 280],
    [278, 531, 532], [535, 274, 275], [274, 535, 522], [284, 540, 539], [540, 284, 285], [540, 285, 541], [287, 542, 286], [542, 287, 530],
    [526, 302, 300], [302, 526, 527], [536, 280, 281], [280, 536, 531], [537, 281, 282], [281, 537, 536], [519, 293, 292], [293, 519, 518],
    [538, 282, 283], [282, 538, 537], [524, 298, 297], [298, 524, 525]
  ].freeze

  # Tinh toa do Y chan nhua truoc (ly_f) & sau (ly_b) theo thong so tuy chinh V50.2:
  # - m12_chan_lui_truoc: 0 = Tu dong sau phao chan (y0_thung + lui_pc + day_pc_eff + 8), >0 = Thu vao tu mep truoc thung (mm).
  # - m13_chan_cach_tuong: Khoang cach tu mep sau chan nhua (sau 52mm) toi mep sau thung/tuong (mac dinh 32mm -> ly_b = saupb - 84).
  def compute_leg_y_positions(cfg, y0_thung, saupb, lui_pc, day_pc_eff)
    lui_in = cfg["m12_chan_lui_truoc"].to_f
    ly_f   = (lui_in > 0.1) ? (y0_thung + lui_in) : (y0_thung + lui_pc + day_pc_eff + 8.0)
    ly_f   = [[ly_f, y0_thung + 5.0].max, saupb - 108.0].min
    cach_t = cfg.key?("m13_chan_cach_tuong") ? [cfg["m13_chan_cach_tuong"].to_f, 0.0].max : 32.0
    ly_b   = saupb - 52.0 - cach_t
    ly_b   = [[ly_b, ly_f + 54.0].max, saupb - 52.0].min
    [ly_f, ly_b]
  end

  # V51.1: Tinh toa do X chan nhua — tu dong thu vao cach mep 2 ben day tu moi ben 20mm (2cm),
  # khong nam sat ra mep ngoai phia 2 hoi! Co gioi han an toan cho tu sieu hep (< 220mm).
  def compute_leg_x_positions(cfg, rong, leg_w = 86.0)
    raw_in = cfg.key?("m14_chan_lui_ben") ? [cfg["m14_chan_lui_ben"].to_f, 0.0].max : 20.0
    max_in = [(rong.to_f - 2.0 * leg_w - 4.0) * 0.5, 0.0].max
    eff_in = [raw_in, max_in].min
    [eff_in, rong.to_f - leg_w - eff_in]
  end

  # Dung Chan nhua 3D that (86 x 52mm): giu nguyen de duoi 19mm & dau bat vit/tai do hoi 20mm,
  # chi co gian doan ong tru giua theo h_leg! rot_deg = 0 (tai do ben trai X=0), 180 (tai do ben phai X=86).
  def add_plastic_leg(parent_ents, name, tag, mat, x, y, h_leg, rot_deg = 0.0)
    return nil if h_leg <= 1.0
    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag

    dz_top = h_leg - 95.0
    uniform = (h_leg < 45.0)
    z_sc = h_leg / 95.0

    pts = CHAN_NHUA_VERTS.map do |vx, vy, vz|
      pz = if uniform
             vz * z_sc
           elsif vz >= 74.5
             vz + dz_top
           elsif vz <= 19.5
             vz
           else
             19.0 + (vz - 19.0) * ((h_leg - 39.0) / 56.0)
           end
      Geom::Point3d.new(vx.mm, vy.mm, pz.mm)
    end

    pm = Geom::PolygonMesh.new(pts.size, CHAN_NHUA_FACES.size)
    pts.each { |pt| pm.add_point(pt) }
    CHAN_NHUA_FACES.each { |a, b, c| pm.add_polygon(a, b, c) }

    grp.entities.fill_from_mesh(pm, true, 0)
    paint_ents(grp.entities, mat)

    # An duong chia tam giac mat phang & lam min mat tru tron / lo vit, giu sac net canh vuong & tai vat
    grp.entities.grep(Sketchup::Edge).each do |e|
      fcs = e.faces
      next unless fcs.size == 2
      ang = fcs[0].normal.angle_between(fcs[1].normal)
      if ang < 0.5.degrees
        e.soft = true; e.smooth = true; e.hidden = true
      elsif ang < 30.degrees
        e.soft = true; e.smooth = true
      else
        e.soft = false; e.smooth = false
      end
    end

    tr = Geom::Transformation.translation([x.mm, y.mm, 0])
    if rot_deg.to_f.abs > 0.01
      tr = tr * Geom::Transformation.rotation([43.0.mm, 26.0.mm, 0], [0, 0, 1], rot_deg.to_f.degrees)
    end
    grp.transformation = tr
    grp
  end


  # Khoan 4 lo moi vit dinh vi chan Phi 3mm (KHONG khoan lo dinh vi Phi 8mm!)
  # tren mat duoi tam Day_Tu (z = z_bot_mm, sau 3.0mm len ben trong van day)

  # Khoan 4 lo lien ket tu xuyen tam Phi 5.5mm (r = 2.75mm) tren Hoi_Trai / Hoi_Phai
  def carve_connector_holes(g_hoi, fixed_x_mm, day_van, pts_yz, mat_hole)
    return 0 unless g_hoi && g_hoi.valid? && pts_yz && !pts_yz.empty? && day_van > 1.0
    ents = g_hoi.entities
    f_out = ents.grep(Sketchup::Face).find do |fc|
      fc.valid? && fc.normal.x.abs > 0.95 && (fc.bounds.center.x.to_mm - fixed_x_mm).abs < 0.8
    end
    return 0 unless f_out
    count = 0
    pts_yz.each do |hy, hz|
      pt = Geom::Point3d.new(fixed_x_mm.mm, hy.to_f.mm, hz.to_f.mm)
      next unless f_out.valid? && f_out.classify_point(pt) == Sketchup::Face::PointInside
      edges = ents.add_circle(pt, [1, 0, 0], 2.75.mm, 18)
      f_disc = ents.grep(Sketchup::Face).find do |fc|
        fc.valid? && fc.loops.length == 1 && (fc.outer_loop.edges - edges).empty?
      end
      next unless f_disc && f_disc.valid?
      before = ents.grep(Sketchup::Face).dup
      dir_in = (f_disc.normal.x >= 0) ? 1.0 : -1.0
      cx_mid = g_hoi.bounds.center.x.to_mm
      in_sign = (cx_mid >= fixed_x_mm) ? 1.0 : -1.0
      f_disc.pushpull((dir_in * in_sign * day_van).mm) rescue nil
      (ents.grep(Sketchup::Face) - before).each do |nf|
        next unless nf && nf.valid?
        nf.material = mat_hole
        nf.back_material = mat_hole
      end
      count += 1
    end
    g_hoi.set_attribute(DICT_BOM, "so_lo_lien_ket_d55", count) if count > 0
    count
  end

  def read_conn_cache(inst, side_key)
    defn = inst.definition
    raw = inst.get_attribute(DICT, side_key)
    raw = defn.get_attribute(DICT, side_key) if raw.nil?
    return [] if raw.nil? || raw.to_s.strip.empty?
    arr = JSON.parse(raw.to_s)
    arr.is_a?(Array) ? arr : []
  rescue
    []
  end

  def write_conn_cache(inst, side_key, pts_yz)
    s = JSON.generate(pts_yz)
    inst.set_attribute(DICT, side_key, s)
    inst.definition.set_attribute(DICT, side_key, s)
  end

  # Bo tri He Treo Tu cho Tu Treo (1: Bas treo am 3D + ranh hau | 2: Khoet lo treo tu tren Hau)
  def apply_wall_hanging_hardware(ents, tags, mats, g_hau, cfg, rong, saupb, y0_thung, z_top, nockin, day_van, hx, hlx, hy, hz, hlz, x_in_l = nil, x_in_r = nil)
    return unless cfg["a02_he_tu"].to_i == 2
    treo_kieu = cfg["u30_treo_kieu"].to_i
    return if treo_kieu == 0

    cach_noc = [[cfg["u31_treo_cach_noc"].to_f, 20.0].max, [hlz - 25.0, 20.0].max].min
    cach_hoi = [[cfg["u32_treo_cach_hoi"].to_f, 5.0].max, [hlx * 0.4, 15.0].max].min
    tw       = [[cfg["u33_treo_rong"].to_f, 12.0].max, [hlx * 0.35, 160.0].min].min
    th       = [[cfg["u34_treo_cao"].to_f, 12.0].max, [hlz * 0.5, 160.0].min].min
    h_shape  = (cfg["u35_treo_hinh"].to_i == 2) ? :circle : :rect

    xl_in = x_in_l.nil? ? day_van : x_in_l.to_f
    xr_in = x_in_r.nil? ? (rong - day_van) : x_in_r.to_f
    z_inner_top = z_top - (nockin ? day_van : 0.0)
    z_center = [[z_top - cach_noc, hz + th * 0.5 + 8.0].max, hz + hlz - th * 0.5 - 4.0].min
    return if hlz < 80.0 || (xr_in - xl_in) < 120.0

    if treo_kieu == 1
      # 1. Bas treo am 3D (2 goc tren trong thung) + ranh moc thep xuyen Hau_Tu
      tag_pk = tags["07_Phu_Kien_3D"]
      bd = [52.0, [hy - y0_thung - 4.0, 30.0].max].min
      bw = [18.0, [tw, 36.0].min].max
      bh = [[th, 36.0].max, [z_inner_top - hz - 8.0, 42.0].min].min
      bz = [z_inner_top - bh, hz + 6.0].max
      [[xl_in, "Trai"], [xr_in - bw, "Phai"]].each do |bx, lbl|
        grp = ents.add_group
        grp.name = "Bas_Treo_#{lbl}"
        grp.layer = tag_pk
        add_box(grp.entities, "Than_Bas", tag_pk, mats[:bas_treo], bx, hy - bd, bz, bw, bd, bh)
        add_box(grp.entities, "Nap_Nhua", tag_pk, mats[:pk_nhom], bx + (lbl == "Trai" ? bw - 3.0 : 0.0), hy - bd + 2.0, bz + 2.0, 3.0, bd - 4.0, bh - 4.0)
        hk_x = (lbl == "Trai") ? (bx + 2.0) : (bx + bw - 10.0)
        add_box(grp.entities, "Moc_Thep", tag_pk, mats[:pk_inox], hk_x, hy, bz + bh * 0.45, 8.0, [saupb - hy + 3.0, day_van + 3.0].max, [bh * 0.35, 16.0].min)
        grp.set_attribute(DICT_BOM, "loai", "bas_treo")
      end
      if g_hau && g_hau.valid?
        sw = [[tw * 0.55, 14.0].max, 24.0].min
        sh = [[bh * 0.72, 24.0].max, [hlz - 20.0, 24.0].min].min
        sy = [bz + bh * 0.20 - hz, 4.0].max
        lx_off = [[xl_in - hx + 2.0, 3.0].max, [hlx - sw - 6.0, 3.0].max].min
        rx_off = [[xr_in - hx - 2.0 - sw, lx_off + sw + 10.0].max, [hlx - sw - 3.0, 3.0].max].min
        bas_holes = [
          { "hinh" => "rect", "x" => lx_off, "y" => sy, "w" => sw, "h" => sh, "ten" => "Ranh bas treo T" },
          { "hinh" => "rect", "x" => rx_off, "y" => sy, "w" => sw, "h" => sh, "ten" => "Ranh bas treo P" }
        ]
        carve_panel_cutouts(g_hau, :y, hy, day_van, hx, hx + hlx, hz, hz + hlz, bas_holes, mats[:bas_treo])
      end
    elsif treo_kieu == 2 && g_hau && g_hau.valid?
      # 2. Khoet lo treo tu truc tiep tren Hau_Tu (Chu nhat hoac Tron, tu can doi xung!)
      if h_shape == :circle
        dia = [[tw, 12.0].max, [hlx * 0.35, hlz * 0.45].min].min
        cx_l = [[cach_hoi, dia * 0.5 + 6.0].max, hlx * 0.45].min
        cx_r = [[hlx - cx_l, cx_l + dia + 10.0].max, hlx - dia * 0.5 - 6.0].min
        cy   = [[z_center - hz, dia * 0.5 + 6.0].max, hlz - dia * 0.5 - 6.0].min
        hang_holes = [
          { "hinh" => "circle", "x" => cx_l, "y" => cy, "d" => dia, "ten" => "Lo treo tu T" },
          { "hinh" => "circle", "x" => cx_r, "y" => cy, "d" => dia, "ten" => "Lo treo tu P" }
        ]
      else
        xl = [[cach_hoi, 6.0].max, [hlx * 0.45 - tw, 6.0].max].min
        xr = [[hlx - xl - tw, xl + tw + 10.0].max, hlx - tw - 6.0].min
        yy = [[z_center - th * 0.5 - hz, 6.0].max, hlz - th - 6.0].min
        hang_holes = [
          { "hinh" => "rect", "x" => xl, "y" => yy, "w" => tw, "h" => th, "ten" => "Lo treo tu T" },
          { "hinh" => "rect", "x" => xr, "y" => yy, "w" => tw, "h" => th, "ten" => "Lo treo tu P" }
        ]
      end
      carve_panel_cutouts(g_hau, :y, hy, day_van, hx, hx + hlx, hz, hz + hlz, hang_holes, mats[:khoet_lo])
    end
  end

  # Lay thong so mat phang Hoi_Trai / Hoi_Phai thuc te cua 1 tu trong he toa do the gioi (mm)
  def cabinet_side_plane(inst, side)
    cfg = read_params(inst)
    return nil unless cfg && cfg["m11_lo_lien_ket"].to_i == 1
    he_tu    = cfg["a02_he_tu"].to_i
    loai_mod = cfg["u01_loai_mod"].to_i
    goc_kieu = cfg["u02_goc_kieu"].to_i
    goc_h    = cfg["u05_goc_huong"].to_i
    rong     = [cfg["lenx"].to_f, 150.0].max
    saupb    = [cfg["leny"].to_f, 150.0].max
    cao      = [cfg["lenz"].to_f, 200.0].max
    cao_chan = (he_tu == 2) ? 0.0 : [cfg["m01_cao_chan"].to_f, 0.0].max
    day_van  = [cfg["m02_day_van"].to_f, 9.0].max
    ket_cau  = cfg["m03_ket_cau"].to_i
    loai_pt  = cfg["r01_loai_pthoat"].to_i
    cao_pt   = (loai_pt > 0) ? [cfg["r02_cao_pthoat"].to_f, 10.0].max : 0.0
    z_top    = cao - cao_pt

    lc = cfg["n01_loai_canh"].to_i
    dk = [cfg["n05_day_kinh"].to_f, 3.0].max
    is_go_cn = (lc == 1 || lc == 2)
    is_go_tn = (lc == 5 || lc == 6 || lc == 7)
    is_go = is_go_cn || is_go_tn
    w_bd = cfg["w05_bien_dang"].to_s; w_tay = cfg["w07_tay_go"].to_s
    is_ll1d = is_go_cn && %w[j_direct u_direct z_direct uj_direct uju_direct].include?(w_tay)
    d_go = is_go_tn ? 20.0 : (is_go_cn && w_bd == "shaker_skd_o" ? 23.0 : (is_ll1d ? 21.0 : 18.0))
    pro_k = (lc == 4) ? [dk - 2.0, 0.0].max : 0.0
    pro_c = ((lc == 4 && cfg["n02_tay_nam"].to_i == 3) || (is_go_cn && w_tay == "alu_c")) ? 2.0 : 0.0
    y_c = (lc == 4) ? [pro_k, pro_c].max : pro_c
    y0_t = if lc == 0 then 0.0
           elsif lc == 3 then 22.0
           elsif lc == 8 then [[cfg["n24_day_khung_bv"].to_f, 16.0].max, 28.0].min + 2.0
           elsif is_go then y_c + d_go + 2.0
           else y_c + 20.0
           end
    y1_t = [2, 5, 7].include?(ket_cau) ? (saupb - day_van) : saupb
    z0_t = cao_chan + ((ket_cau >= 4 && !(he_tu == 2 && cfg["m08_bo_day_treo"].to_i > 0)) ? day_van : 0.0)
    z1_t = z_top - (((ket_cau >= 4) && (he_tu == 2 || he_tu == 3 || cfg["m04_so_xa"].to_i == 3)) ? day_van : 0.0)

    if (loai_mod == 2 || loai_mod == 3) && goc_kieu == 1
      sy = [[cfg["u04_goc_sau_y"].to_f, 180.0].max, saupb - 120.0].min
      sy_t = [sy - y0_t, 100.0].max
      y_arm = saupb - sy_t
      y0_t = ((side == :left && goc_h == 2) || (side == :right && goc_h == 1)) ? y_arm : 0.0
      y1_t = saupb
    elsif (loai_mod == 2 || loai_mod == 3) && goc_kieu == 2
      sy = [[cfg["u04_goc_sau_y"].to_f, 180.0].max, saupb - 120.0].min
      sx = [[cfg["u03_goc_sau_x"].to_f, 180.0].max, rong - 120.0].min
      dx = [rong - sx, 50.0].max; dy = [saupb - sy, 50.0].max; len_d = Math.hypot(dx, dy)
      if (side == :left && goc_h == 2) || (side == :right && goc_h == 1)
        y0_t = [(saupb - sy) + y0_t * (len_d / dx), saupb - 80.0].min
      else
        y0_t = day_van
      end
      y1_t = saupb
    end

    tr = inst.transformation
    x_loc = (side == :left) ? 0.0 : rong
    p_org = Geom::Point3d.new(x_loc.mm, 0, 0).transform(tr)
    n_vec = Geom::Vector3d.new(side == :left ? -1 : 1, 0, 0).transform(tr).normalize
    y_vec = Geom::Vector3d.new(0, 1, 0).transform(tr).normalize
    z_vec = Geom::Vector3d.new(0, 0, 1).transform(tr).normalize
    { inst: inst, he_tu: he_tu, side: side, p0: p_org, n: n_vec, yv: y_vec, zv: z_vec, y0: y0_t, y1: y1_t, z0: z0_t, z1: z1_t, tr: tr, day_van: day_van }
  end

  # Tu dong quet toan bo tu NB trong model -> tinh 4 lo lien ket Phi 5.5mm cho cac tu chung he dung sat nhau
  def sync_neighbor_connector_holes(model = Sketchup.active_model, transparent = false)
    return 0 unless model && !@syncing_conn && !@rebuilding
    @syncing_conn = true
    cabs = model.active_entities.grep(Sketchup::ComponentInstance).select { |c| is_nb_cabinet?(c) }
    new_l = {}
    new_r = {}
    cabs.each { |c| new_l[c] = []; new_r[c] = [] }

    planes_l = cabs.map { |c| cabinet_side_plane(c, :left) }.compact
    planes_r = cabs.map { |c| cabinet_side_plane(c, :right) }.compact

    planes_r.each do |pr|
      planes_l.each do |pl|
        next if pr[:inst] == pl[:inst]
        next if pr[:he_tu] != pl[:he_tu]
        next if pr[:n].dot(pl[:n]) > -0.98
        gap = (pl[:p0] - pr[:p0]).dot(pr[:n]).to_mm.abs
        next if gap > 5.0
        next if pr[:yv].dot(pl[:yv]) < 0.98 || pr[:zv].dot(pl[:zv]) < 0.98

        rel = pl[:p0] - pr[:p0]
        dy_b = rel.dot(pr[:yv]).to_mm
        dz_b = rel.dot(pr[:zv]).to_mm
        y_ov0 = [pr[:y0], pl[:y0] + dy_b].max
        y_ov1 = [pr[:y1], pl[:y1] + dy_b].min
        z_ov0 = [pr[:z0], pl[:z0] + dz_b].max
        z_ov1 = [pr[:z1], pl[:z1] + dz_b].min
        next if (y_ov1 - y_ov0) < 120.0 || (z_ov1 - z_ov0) < 150.0

        my = [65.0, (y_ov1 - y_ov0) * 0.20].min
        mz = [85.0, (z_ov1 - z_ov0) * 0.20].min
        yf = y_ov0 + my; yb = y_ov1 - my
        zb = z_ov0 + mz; zt = z_ov1 - mz
        [[yf, zb], [yf, zt], [yb, zb], [yb, zt]].each do |hy, hz|
          new_r[pr[:inst]] << [hy.round(1), hz.round(1)]
          new_l[pl[:inst]] << [(hy - dy_b).round(1), (hz - dz_b).round(1)]
        end
      end
    end

    changed = []
    cabs.each do |c|
      cur_l = read_conn_cache(c, "_conn_l")
      cur_r = read_conn_cache(c, "_conn_r")
      nl = new_l[c].uniq.sort
      nr = new_r[c].uniq.sort
      if cur_l.sort != nl || cur_r.sort != nr
        changed << [c, nl, nr]
      end
    end

    return 0 if changed.empty?
    model.start_operation("Dong bo Lo Lien Ket Tu NB (D5.5)", true, false, transparent)
    changed.each do |c, nl, nr|
      write_conn_cache(c, "_conn_l", nl)
      write_conn_cache(c, "_conn_r", nr)
      rebuild_cabinet(c, read_params(c))
    end
    model.commit_operation
    changed.size
  rescue
    0
  ensure
    @syncing_conn = false
  end

  def add_angled_hinge_plate(parent_ents, name, tag, mat, px, py, pz, nx_in, ny_in)
    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag
    nv = Geom::Vector3d.new(nx_in, ny_in, 0).normalize
    [-16.0, 16.0].each do |dz|
      f = grp.entities.add_face(grp.entities.add_circle([px.mm, py.mm, (pz + dz).mm], nv, 2.5.mm, 12))
      if f
        f.reverse! if f.normal.dot(nv) < 0
        f.pushpull(6.0.mm)
      end
    end
    paint_ents(grp.entities, mat)
    grp
  end

  def carve_leg_holes_on_bottom(g_day, z_bot_mm, leg_list, mat_hole)
    return 0 unless g_day && g_day.valid? && leg_list && !leg_list.empty?
    ents = g_day.entities
    f_bot = ents.grep(Sketchup::Face).find do |fc|
      fc.valid? && fc.normal.z < -0.9 && (fc.bounds.min.z.to_mm - z_bot_mm).abs < 0.8
    end
    return 0 unless f_bot

    local_screws = [[27.5, 9.0], [76.5, 9.0], [27.5, 43.0], [76.5, 43.0]]
    count = 0
    leg_list.each do |_ln, lx, ly, rot_deg|
      rad = rot_deg.to_f.degrees
      cs = Math.cos(rad)
      sn = Math.sin(rad)
      local_screws.each do |hx0, hy0|
        dx = hx0 - 43.0
        dy = hy0 - 26.0
        hx = lx.to_f + 43.0 + dx * cs - dy * sn
        hy = ly.to_f + 26.0 + dx * sn + dy * cs
        pt = Geom::Point3d.new(hx.mm, hy.mm, z_bot_mm.mm)
        next unless f_bot.valid? && f_bot.classify_point(pt) == Sketchup::Face::PointInside
        edges = ents.add_circle(pt, [0, 0, -1], 1.5.mm, 16)
        f_disc = ents.grep(Sketchup::Face).find do |fc|
          fc.valid? && fc.loops.length == 1 && (fc.outer_loop.edges - edges).empty?
        end
        next unless f_disc && f_disc.valid?
        before = ents.grep(Sketchup::Face).dup
        push_dir = (f_disc.normal.z < 0) ? -3.0.mm : 3.0.mm
        f_disc.pushpull(push_dir)
        (ents.grep(Sketchup::Face) - before + [f_disc]).each do |fc|
          next unless fc && fc.valid?
          fc.material = mat_hole
          fc.back_material = mat_hole
        end
        count += 1
      end
    end
    g_day.set_attribute(DICT_BOM, "so_lo_chan_d3", count)
    count
  end

  def add_hinge_plate(parent_ents, name, tag, mat, x, y, z, dir_x)
    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag
    ents = grp.entities
    x_s = x + (dir_x > 0 ? -0.2 : 0.2)
    [-16.0, 16.0].each do |dz|
      fh = ents.add_face(ents.add_circle([x_s.mm, y.mm, (z + dz).mm], [dir_x, 0, 0], 2.5.mm, 12))
      if fh
        fh.reverse! if (fh.normal.x * dir_x) < 0
        fh.pushpull(10.2.mm)
      end
    end
    paint_ents(ents, mat)
    grp
  end

  def add_basket(parent_ents, name, tag, mat, x, y, z, w, d, h)
    return if w <= 40.0 || d <= 40.0 || h <= 20.0
    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag
    ents = grp.entities
    t = 12.0
    fb = ents.add_face([[x.mm,y.mm,z.mm],[(x+w).mm,y.mm,z.mm],[(x+w).mm,(y+d).mm,z.mm],[x.mm,(y+d).mm,z.mm]])
    if fb; fb.reverse! if fb.normal.z < 0; fb.pushpull(t.mm); end
    [
      [[x,y],[x+w,y],[x+w,y+t],[x,y+t]],
      [[x,y+d-t],[x+w,y+d-t],[x+w,y+d],[x,y+d]],
      [[x,y+t],[x+t,y+t],[x+t,y+d-t],[x,y+d-t]],
      [[x+w-t,y+t],[x+w,y+t],[x+w,y+d-t],[x+w-t,y+d-t]]
    ].each do |rpts|
      f = ents.add_face(rpts.map { |px, py| [px.mm, py.mm, (z + h - t).mm] })
      if f; f.reverse! if f.normal.z < 0; f.pushpull(t.mm); end
    end
    [[x,y],[x+w-t,y],[x,y+d-t],[x+w-t,y+d-t]].each do |px, py|
      f = ents.add_face([[px.mm,py.mm,(z+t).mm],[(px+t).mm,py.mm,(z+t).mm],[(px+t).mm,(py+t).mm,(z+t).mm],[px.mm,(py+t).mm,(z+t).mm]])
      if f; f.reverse! if f.normal.z < 0; f.pushpull((h - 2*t).mm); end
    end
    paint_ents(ents, mat)
    grp
  end

  def add_crown_molding(parent_ents, name, tag, mat, x, y, z, w, h)
    return if w <= 1.0 || h <= 1.0
    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag
    sz = h / 80.0
    prof = [[0.0, 0.0], [24.0, 0.0], [24.0, 80.0], [10.0, 80.0], [10.0, 62.0], [4.0, 46.0], [4.0, 18.0], [0.0, 12.0]]
    l1 = prof.map { |py, pz| [x.mm,       (y + py).mm, (z + pz*sz).mm] }
    l2 = prof.map { |py, pz| [(x + w).mm, (y + py).mm, (z + pz*sz).mm] }
    loft_loops(grp.entities, l1, l2, mat, false, false)
    grp
  end

  # Phao nhom kinh 19x19mm: 4 thanh nhom phao rieng cat vat 45 do + tam kinh lua am trong ranh 19x19 (tuy chinh tru_kinh_in)
  def add_glass_molding_19(parent_ents, name, tag, mat_nhom, mat_kinh, x, y, z, w, h, dk_in, tru_kinh_in = 3.0)
    return nil if w <= 1.0 || h <= 1.0
    # Neu ban phao qua hep (< 39mm), dung thanh nhom dac 19mm de tranh chong cheo goc vat 45 do
    if w < 39.0 || h < 39.0
      return add_box(parent_ents, name, tag, mat_nhom, x, y, z, w, 19.0, h)
    end

    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag
    ents = grp.entities

    x0 = x; x1 = x + w
    z0 = z; z1 = z + h
    d_p = 19.0

    # 4 thanh nhom phao 19x19 cat vat 45 do
    fg = ents.add_group; fg.name = "Khung_Nhom_Phao_19"; fg.layer = tag
    fents = fg.entities

    gb = fents.add_group; gb.name = "Thanh_Duoi"; gb.layer = tag
    lb1 = PROFILE_PHAO_19.map { |u, v| [(x0 + u).mm, (y + d_p - v).mm, (z0 + u).mm] }
    lb2 = PROFILE_PHAO_19.map { |u, v| [(x1 - u).mm, (y + d_p - v).mm, (z0 + u).mm] }
    loft_loops(gb.entities, lb1, lb2, mat_nhom, false, false)

    gt = fents.add_group; gt.name = "Thanh_Tren"; gt.layer = tag
    lt1 = PROFILE_PHAO_19.map { |u, v| [(x0 + u).mm, (y + d_p - v).mm, (z1 - u).mm] }
    lt2 = PROFILE_PHAO_19.map { |u, v| [(x1 - u).mm, (y + d_p - v).mm, (z1 - u).mm] }
    loft_loops(gt.entities, lt1, lt2, mat_nhom, false, false)

    gl = fents.add_group; gl.name = "Thanh_Trai"; gl.layer = tag
    ll1 = PROFILE_PHAO_19.map { |u, v| [(x0 + u).mm, (y + d_p - v).mm, (z0 + u).mm] }
    ll2 = PROFILE_PHAO_19.map { |u, v| [(x0 + u).mm, (y + d_p - v).mm, (z1 - u).mm] }
    loft_loops(gl.entities, ll1, ll2, mat_nhom, false, false)

    gr = fents.add_group; gr.name = "Thanh_Phai"; gr.layer = tag
    lr1 = PROFILE_PHAO_19.map { |u, v| [(x1 - u).mm, (y + d_p - v).mm, (z0 + u).mm] }
    lr2 = PROFILE_PHAO_19.map { |u, v| [(x1 - u).mm, (y + d_p - v).mm, (z1 - u).mm] }
    loft_loops(gr.entities, lr1, lr2, mat_nhom, false, false)

    # Tam kinh lua am ranh: tru kinh tong moi chieu theo tru_kinh_in (mac dinh 3.0mm = 1.5mm moi ben)
    tru_k = [[tru_kinh_in.to_f, 0.0].max, [w - 4.0, h - 4.0].min].min
    off_k = tru_k / 2.0
    gw = w - tru_k; gh = h - tru_k
    if gw > 4.0 && gh > 4.0
      dk_eff = [[dk_in.to_f, 3.0].max, 5.5].min
      gk_p = add_box(ents, "Tam_Kinh_Phao", tag, mat_kinh, x0 + off_k, y + 1.45, z0 + off_k, gw, dk_eff, gh)
      tag_glass_bom(gk_p, "Phao_19x19", w, h, tru_k, gw, gh, dk_eff, mat_kinh)
    end
    grp
  end

  # ---------------- 2b. BO DUNG OP KINH & OP KHUNG NHOM KINH BAN 53 / 20x20 (DUNG CHUNG TICH HOP & ROI) ----------------
  # He toa do cuc bo chuan: x in [0..w], z in [0..h], mat truoc y = 0.0, mat sau ap vao tu/tuong y = d_total!
  def add_plain_glass_panel(parent_ents, name, tag, mat_kinh, w, d_kinh, h, bevel_mm = 2.0)
    return [nil, 0.0] if w <= 10.0 || h <= 10.0
    dk = [[d_kinh.to_f, 3.0].max, 19.0].min
    b  = [[bevel_mm.to_f, 0.0].max, [dk - 0.5, w * 0.2, h * 0.2].min].min
    if b > 0.2 && w > 12.0 && h > 12.0
      grp = parent_ents.add_group
      grp.name = name
      grp.layer = tag
      l_back  = [[0.0, dk.mm, 0.0], [w.mm, dk.mm, 0.0], [w.mm, dk.mm, h.mm], [0.0, dk.mm, h.mm]]
      l_mid   = [[0.0, b.mm,  0.0], [w.mm, b.mm,  0.0], [w.mm, b.mm,  h.mm], [0.0, b.mm,  h.mm]]
      l_front = [[b.mm, 0.0, b.mm], [(w - b).mm, 0.0, b.mm], [(w - b).mm, 0.0, (h - b).mm], [b.mm, 0.0, (h - b).mm]]
      loft_loops(grp.entities, l_back, l_mid,   mat_kinh, false, true)
      loft_loops(grp.entities, l_mid,  l_front, mat_kinh, true,  false)
      tag_glass_bom(grp, "Op_Kinh", w, h, 0.0, w, h, dk, mat_kinh)
      [grp, dk]
    else
      gb = add_box(parent_ents, name, tag, mat_kinh, 0.0, 0.0, 0.0, w, dk, h)
      tag_glass_bom(gb, "Op_Kinh", w, h, 0.0, w, h, dk, mat_kinh)
      [gb, dk]
    end
  end

  def frame_glass_total_depth(he_nk, dk_in, d_frame_in = 20.0)
    dk = [[dk_in.to_f, 3.0].max, 12.0].min
    if he_nk == 4
      18.0 + [dk - 2.0, 0.0].max
    elsif he_nk == 8
      [[d_frame_in.to_f, 16.0].max, 28.0].min
    else
      20.0
    end
  end

  def add_frame_glass_panel(parent_ents, name, tag, mat_nhom, mat_kinh, w, h, he_nk, vien_k, dk_in, d_frame_in = 20.0, tru_kinh_in = 0.0)
    return [nil, 0.0] if w <= 10.0 || h <= 10.0
    dk = [[dk_in.to_f, 3.0].max, 12.0].min
    if he_nk == 4
      rim   = [[vien_k.to_f, 0.0].max, 25.0].min
      prof  = profile_53_for(rim)
      d_f   = 18.0
      g_off = rim
      y_sh  = [dk - 2.0, 0.0].max
      d_tot = d_f + y_sh
    else
      rim   = (vien_k.to_f > 0.5) ? vien_k.to_f : (he_nk == 8 ? 10.0 : 5.0)
      fw_t  = (he_nk == 8) ? [rim + 12.0, 22.0].max : 20.0
      prof, g_off_auto, _pw, d_f = profile_bovien_for(rim, fw_t, (he_nk == 8 ? d_frame_in : 20.0))
      g_off = (tru_kinh_in.to_f > 0.01) ? (tru_kinh_in.to_f / 2.0) : g_off_auto
      y_sh  = 0.0
      d_tot = d_f
    end

    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag
    ents = grp.entities

    if w > 45.0 && h > 45.0
      fg = ents.add_group; fg.name = (he_nk == 4 ? "Khung_Nhom_53" : "Khung_Nhom_BoVien"); fg.layer = tag; fe = fg.entities
      gb = fe.add_group; gb.name = "Thanh_Duoi"; gb.layer = tag
      loft_loops(gb.entities, prof.map { |u, v| [u.mm, (y_sh + d_f - v).mm, u.mm] }, prof.map { |u, v| [(w - u).mm, (y_sh + d_f - v).mm, u.mm] }, mat_nhom, false, false)
      gt = fe.add_group; gt.name = "Thanh_Tren"; gt.layer = tag
      loft_loops(gt.entities, prof.map { |u, v| [u.mm, (y_sh + d_f - v).mm, (h - u).mm] }, prof.map { |u, v| [(w - u).mm, (y_sh + d_f - v).mm, (h - u).mm] }, mat_nhom, false, false)
      gl = fe.add_group; gl.name = "Thanh_Trai"; gl.layer = tag
      loft_loops(gl.entities, prof.map { |u, v| [u.mm, (y_sh + d_f - v).mm, u.mm] }, prof.map { |u, v| [u.mm, (y_sh + d_f - v).mm, (h - u).mm] }, mat_nhom, false, false)
      gr = fe.add_group; gr.name = "Thanh_Phai"; gr.layer = tag
      loft_loops(gr.entities, prof.map { |u, v| [(w - u).mm, (y_sh + d_f - v).mm, u.mm] }, prof.map { |u, v| [(w - u).mm, (y_sh + d_f - v).mm, (h - u).mm] }, mat_nhom, false, false)

      gw = w - 2.0 * g_off; gh = h - 2.0 * g_off
      if gw > 10.0 && gh > 10.0
        if he_nk == 4
          b = [2.0, gw * 0.2, gh * 0.2].min
          gk = ents.add_group; gk.name = "Tam_Kinh_53"; gk.layer = tag
          yb = y_sh + 2.0; yf = yb - dk; ym = yf + 2.0
          lb = [[g_off.mm,yb.mm,g_off.mm],[(w-g_off).mm,yb.mm,g_off.mm],[(w-g_off).mm,yb.mm,(h-g_off).mm],[g_off.mm,yb.mm,(h-g_off).mm]]
          lm = [[g_off.mm,ym.mm,g_off.mm],[(w-g_off).mm,ym.mm,g_off.mm],[(w-g_off).mm,ym.mm,(h-g_off).mm],[g_off.mm,ym.mm,(h-g_off).mm]]
          lf = [[(g_off+b).mm,yf.mm,(g_off+b).mm],[(w-g_off-b).mm,yf.mm,(g_off+b).mm],[(w-g_off-b).mm,yf.mm,(h-g_off-b).mm],[(g_off+b).mm,yf.mm,(h-g_off-b).mm]]
          loft_loops(gk.entities, lb, lm, mat_kinh, false, true)
          loft_loops(gk.entities, lm, lf, mat_kinh, true,  false)
          tag_glass_bom(gk, "Op_Khung_53", w, h, 2.0 * g_off, gw, gh, dk, mat_kinh)
        else
          dk_op = [dk, 6.0].min
          gko = add_box(ents, "Tam_Kinh_Op", tag, mat_kinh, g_off, 1.0, g_off, gw, dk_op, gh)
          tag_glass_bom(gko, (he_nk == 8 ? "Op_Khung_BoVien" : "Op_Khung_20x20"), w, h, 2.0 * g_off, gw, gh, dk_op, mat_kinh)
        end
      end
    else
      add_box(ents, "Thanh_Nhom_Op", tag, mat_nhom, 0.0, 0.0, 0.0, w, d_tot, h)
    end
    [grp, d_tot]
  end

  def integrated_cladding_depth(cfg, d_canh_go = 18.0)
    loai = cfg["t03_op_loai"].to_i
    dk   = [[cfg["t06_op_day_kinh"].to_f, 3.0].max, 19.0].min
    case loai
    when 1 then dk
    when 2 then frame_glass_total_depth(4, dk, 18.0)
    when 3 then 20.0
    when 4 then d_canh_go.to_f
    else 0.0
    end
  end

  # ---------------- 3. CANH GO (PHANG / VAT 45) + KHOET CHEN BAN LE THAT ----------------
  def carve_circle_on_back(ents, hx_mm, y_back_mm, hz_mm, r_mm, depth_mm, segs, mat_cup)
    edges = ents.add_circle([hx_mm.mm, y_back_mm.mm, hz_mm.mm], [0, 1, 0], r_mm.mm, segs)
    f_disc = ents.grep(Sketchup::Face).find do |fc|
      fc.valid? && fc.loops.length == 1 && (fc.outer_loop.edges - edges).empty?
    end
    return unless f_disc && f_disc.valid?
    before = ents.grep(Sketchup::Face).dup
    dir = f_disc.normal.y > 0 ? -1 : 1
    f_disc.pushpull(dir * depth_mm.mm)
    (ents.grep(Sketchup::Face) - before + [f_disc]).each do |fc|
      next unless fc && fc.valid?
      fc.material = mat_cup
      fc.back_material = mat_cup
    end
  end

  # ---------------- 3b. ENGINE BIEN DANG MAT CANH & TAY AM AN CUONG (22 BIEN DANG + 9 TAY AM/CJ) ----------------
  # [rail_w, relief_d, [[u, y], ...]] (u = tu mep ngoai vao trong, y = 0 mat truoc .. relief_d)
  WOOD_SHAKER_SPECS = {
    "shaker_skd_s"  => [20.0, 5.0, [[0.0,0.0],[20.0,0.0],[20.0,5.0],[0.0,5.0]]],
    "shaker_skd_bs" => [20.0, 5.0, [[0.0,0.0],[15.0,0.0],[20.0,5.0],[0.0,5.0]]],
    "shaker_skd_m"  => [10.0, 4.0, [[0.0,0.0],[10.0,0.0],[10.0,4.0],[0.0,4.0]]],
    "shaker_skd_m2" => [20.0, 5.0, [[0.0,0.0],[10.0,0.0],[10.0,2.5],[20.0,2.5],[20.0,5.0],[0.0,5.0]]],
    "shaker_skd_m3" => [14.0, 4.5, [[0.0,0.0],[9.5,0.0],[14.0,4.5],[0.0,4.5]]],
    "shaker_skd_c"  => [50.0, 6.0, [[0.0,0.0],[50.0,0.0],[50.0,6.0],[0.0,6.0]]],
    "shaker_skd_o"  => [50.0, 8.0, [[0.0,0.0],[48.0,0.0],[50.0,2.0],[50.0,8.0],[0.0,8.0]]],
    "shaker_skd_d"  => [68.0, 6.5, [[0.0,0.0],[50.0,0.0],[50.0,3.0],[68.0,3.0],[68.0,6.5],[0.0,6.5]]],
    "shaker_skd_td" => [50.0, 6.0, [[0.0,0.0],[25.0,0.0],[25.0,3.0],[50.0,3.0],[50.0,6.0],[0.0,6.0]]],
    "3d_3d13"       => [45.0, 5.5, [[0.0,0.0],[45.0,0.0],[45.0,5.5],[0.0,5.5]]],
    "3d_3d15"       => [55.0, 6.0, [[0.0,0.0],[42.0,0.0],[45.0,2.5],[51.0,2.5],[55.0,6.0],[0.0,6.0]]],
    "3d_3d18"       => [50.0, 6.0, [[0.0,0.0],[46.0,0.0],[50.0,3.0],[50.0,6.0],[0.0,6.0]]],
    "3d_3d19"       => [55.0, 6.0, [[0.0,0.0],[46.0,0.0],[50.0,2.5],[55.0,6.0],[0.0,6.0]]]
  }.freeze

  def wood_edge_handle_band(h_type, d_canh)
    case h_type
    when "bevel_k"    then [d_canh.to_f, 18.0].max
    when "j_direct"   then 44.0
    when "u_direct"   then 42.0
    when "z_direct"   then 32.0
    when "uj_direct"  then 56.0
    when "uju_direct" then 68.0
    else 0.0
    end
  end

  # Mat cat 2D [u, y] (u = 0 mep tay nam .. span mep doi dien, y = 0 mat truoc .. d mat sau)
  def wood_edge_handle_profile(h_type, span, d_canh)
    d = d_canh.to_f
    s = span.to_f
    case h_type
    when "bevel_k"
      nose  = [3.0, d - 1.0].min
      bev_u = [d - nose, s - 5.0].min
      [[0.0, 0.0], [0.0, nose], [bev_u, d], [s, d], [s, 0.0]]
    when "j_direct"
      back_w = [6.0, d - 14.0].max
      y_grv  = d - back_w
      u_lip  = [16.0, s * 0.35].min
      u_bot  = [40.0, s * 0.78].min
      [
        [0.0, y_grv], [0.0, d], [s, d], [s, 0.0], [u_lip, 0.0],
        [u_lip + 2.0, 1.0], [u_lip + 4.0, 3.0], [u_lip + 4.0, 6.0],
        [u_bot - 6.0, y_grv - 2.0], [u_bot - 3.0, y_grv], [u_bot, y_grv]
      ]
    when "u_direct"
      y_grv = [11.0, d - 6.0].min
      u1    = 10.0
      u2    = [36.0, s - 6.0].min
      return [[0.0, 0.0], [0.0, d], [s, d], [s, 0.0]] if u2 <= u1 + 8.0
      [
        [0.0, 0.0], [0.0, d], [s, d], [s, 0.0],
        [u2, 0.0], [u2, y_grv - 3.0], [u2 - 3.0, y_grv],
        [u1 + 3.0, y_grv], [u1, y_grv - 3.0], [u1, 0.0]
      ]
    when "z_direct"
      y_grv = [12.0, d - 6.0].min
      u1    = [26.0, s - 6.0].min
      [[0.0, y_grv], [0.0, d], [s, d], [s, 0.0], [u1, 0.0], [u1, y_grv]]
    when "uj_direct"
      return wood_edge_handle_profile("j_direct", s, d) if s < 54.0
      back_w = [6.0, d - 14.0].max
      y_grv  = d - back_w
      u_lip  = 15.0; u_bot = 34.0
      ug1    = 42.0; ug2   = 50.0; yg2 = [6.0, d - 8.0].min
      [
        [0.0, y_grv], [0.0, d], [s, d], [s, 0.0],
        [ug2, 0.0], [ug2, yg2], [ug1, yg2], [ug1, 0.0],
        [u_lip, 0.0], [u_lip + 3.0, 2.5], [u_lip + 3.0, 6.0],
        [u_bot - 4.0, y_grv], [u_bot, y_grv]
      ]
    when "uju_direct"
      return wood_edge_handle_profile("u_direct", s, d) if s < 64.0
      y1 = [6.0, d - 8.0].min
      y2 = [12.0, d - 6.0].min
      [
        [0.0, 0.0], [0.0, d], [s, d], [s, 0.0],
        [58.0, 0.0], [58.0, y1], [52.0, y1], [52.0, 0.0],
        [44.0, 0.0], [44.0, y2 - 2.5], [41.5, y2], [24.5, y2], [22.0, y2 - 2.5], [22.0, 0.0],
        [14.0, 0.0], [14.0, y1], [8.0, y1], [8.0, 0.0]
      ]
    else
      [[0.0, 0.0], [0.0, d], [s, d], [s, 0.0]]
    end
  end

  def extrude_edge_profile(ents, prof_uy, h_edge, fx0, fx1, fz0, fz1, mat, smooth_curves = true)
    l1 = []
    l2 = []
    prof_uy.each do |u, ry|
      case h_edge
      when :top
        l1 << [fx0.mm, ry.mm, (fz1 - u).mm]
        l2 << [fx1.mm, ry.mm, (fz1 - u).mm]
      when :bottom
        l1 << [fx0.mm, ry.mm, (fz0 + u).mm]
        l2 << [fx1.mm, ry.mm, (fz0 + u).mm]
      when :left
        l1 << [(fx0 + u).mm, ry.mm, fz0.mm]
        l2 << [(fx0 + u).mm, ry.mm, fz1.mm]
      when :right
        l1 << [(fx1 - u).mm, ry.mm, fz0.mm]
        l2 << [(fx1 - u).mm, ry.mm, fz1.mm]
      end
    end
    loft_loops(ents, l1, l2, mat, false, false)
    if smooth_curves
      ents.grep(Sketchup::Edge).each do |e|
        fcs = e.faces
        next unless fcs.size == 2
        if fcs[0].normal.angle_between(fcs[1].normal) < 28.degrees
          e.soft = true; e.smooth = true
        end
      end
    end
  end

  # Tao mat cat song/soc 3D [s, y] trong doan [s0..s1], y=0 mat truoc .. y_base mat sau
  def build_fluted_profile(style, s0, s1, y_base, y_top = 0.0)
    len = s1 - s0
    return [[s0, y_top], [s0, y_base], [s1, y_base], [s1, y_top]] if len < 16.0
    front = []
    case style
    when "3d_3d01"
      # 3D01 Gon song sin (buoc 24mm, sau 3.5mm)
      pitch = 24.0; amp = 3.5; steps = 6
      n_seg = [(len / (pitch / steps)).round, 8].max
      n_seg.downto(0) do |i|
        sv = s0 + len * i.to_f / n_seg
        yv = y_top + amp * 0.5 * (1.0 - Math.cos(2.0 * Math::PI * (sv - s0) / pitch))
        front << [sv, yv]
      end
    when "3d_3d02"
      # 3D02 Soc ranh vuong (nan 16mm, ranh 8mm x sau 3.5mm)
      pitch = 24.0; g_w = 8.0; dep = 3.5
      pts_f = [[s0, y_top]]
      pos = s0 + 8.0
      while pos + g_w < s1 - 4.0
        pts_f << [pos, y_top] << [pos, y_top + dep] << [pos + g_w, y_top + dep] << [pos + g_w, y_top]
        pos += pitch
      end
      pts_f << [s1, y_top]
      front = pts_f.reverse
    when "3d_3d03"
      # 3D03 Soc ranh tron Fluted (go 5mm, ranh ban nguyet 17mm x sau 3.5mm)
      pitch = 22.0; r_w = 5.0; g_w = 17.0; dep = 3.5
      pts_f = [[s0, y_top]]
      pos = s0 + r_w
      while pos + g_w < s1 - 3.0
        pts_f << [pos, y_top]
        (1..5).each do |k|
          t = k / 6.0
          sv = pos + g_w * t
          yv = y_top + dep * Math.sin(Math::PI * t)
          pts_f << [sv, yv]
        end
        pts_f << [pos + g_w, y_top]
        pos += pitch
      end
      pts_f << [s1, y_top]
      front = pts_f.reverse
    when "3d_3d04"
      # 3D04 Hinh thoi / Ranh chu V (buoc 24mm, sau 4.0mm)
      pitch = 24.0; dep = 4.0
      pts_f = [[s0, y_top]]
      pos = s0
      while pos + pitch <= s1 + 0.1
        pts_f << [pos + pitch * 0.5, y_top + dep] << [[pos + pitch, s1].min, y_top]
        pos += pitch
      end
      pts_f << [s1, y_top] if (s1 - pts_f.last[0]).abs > 0.2
      front = pts_f.reverse
    when "3d_3d05"
      # 3D05 Hinh thang (dinh 10mm, vat 3mm, day 10mm, sau 3.5mm, buoc 26mm)
      pitch = 26.0; dep = 3.5
      pts_f = [[s0, y_top]]
      pos = s0 + 5.0
      while pos + 16.0 < s1 - 3.0
        pts_f << [pos, y_top] << [pos + 3.0, y_top + dep] << [pos + 13.0, y_top + dep] << [pos + 16.0, y_top]
        pos += pitch
      end
      pts_f << [s1, y_top]
      front = pts_f.reverse
    when "3d_3d08", "3d_3d13"
      # 3D08 / 3D13 Soc song song manh (nan 11mm, ranh 5mm x sau 3.0mm)
      pitch = (style == "3d_3d13") ? 18.0 : 16.0
      g_w   = (style == "3d_3d13") ? 6.0  : 5.0
      dep   = 3.0
      pts_f = [[s0, y_top]]
      pos = s0 + (pitch - g_w) * 0.5
      while pos + g_w < s1 - 3.0
        pts_f << [pos, y_top] << [pos, y_top + dep] << [pos + g_w, y_top + dep] << [pos + g_w, y_top]
        pos += pitch
      end
      pts_f << [s1, y_top]
      front = pts_f.reverse
    else
      return [[s0, y_top], [s0, y_base], [s1, y_base], [s1, y_top]]
    end

    poly = [[s0, y_base], [s1, y_base]] + front
    clean = []
    poly.each do |ps, py|
      if clean.empty? || (clean.last[0] - ps).abs > 0.05 || (clean.last[1] - py).abs > 0.05
        clean << [ps, py]
      end
    end
    clean
  end

  # Dung tam soc/song 3D co ho tro VAT 45 DO TRUC TIEP VAO THAN TAM (khong ve them thanh 45 dat len!)
  def add_fluted_slab(parent_ents, name, tag, mat, fx0, fx1, fz0, fz1, y_top, y_base, style, horiz = false, bevel_edge = nil)
    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag
    flute_dep = (style == "3d_3d04") ? 4.0 : ((style == "3d_3d08" || style == "3d_3d13") ? 3.0 : 3.5)
    nose = [3.0, y_top + flute_dep + 0.5].max
    bev_u = [y_base - nose, 1.0].max

    if horiz
      prof = build_fluted_profile(style, fz0, fz1, y_base, y_top)
      if bevel_edge == :top || bevel_edge == :bottom
        b_u = [bev_u, (fz1 - fz0) * 0.35].min
        front = prof[2..-1]
        prof_b = if bevel_edge == :top
                   [[fz0, y_base], [fz1 - b_u, y_base], [fz1, nose]] + front
                 else
                   [[fz0, nose], [fz0 + b_u, y_base], [fz1, y_base]] + front
                 end
        l1 = prof_b.map { |sz, ry| [fx0.mm, ry.mm, sz.mm] }
        l2 = prof_b.map { |sz, ry| [fx1.mm, ry.mm, sz.mm] }
        loft_loops(grp.entities, l1, l2, mat, false, false)
      elsif (bevel_edge == :left || bevel_edge == :right) && (fx1 - fx0) > (bev_u + 10.0)
        prof_e = prof.dup
        prof_e[0] = [prof[0][0], nose]
        prof_e[1] = [prof[1][0], nose]
        if bevel_edge == :right
          xm = fx1 - bev_u
          l_a = prof.map   { |sz, ry| [fx0.mm, ry.mm, sz.mm] }
          l_m = prof.map   { |sz, ry| [xm.mm,  ry.mm, sz.mm] }
          l_b = prof_e.map { |sz, ry| [fx1.mm, ry.mm, sz.mm] }
          loft_loops(grp.entities, l_a, l_m, mat, false, true)
          loft_loops(grp.entities, l_m, l_b, mat, true,  false)
        else
          xm = fx0 + bev_u
          l_a = prof_e.map { |sz, ry| [fx0.mm, ry.mm, sz.mm] }
          l_m = prof.map   { |sz, ry| [xm.mm,  ry.mm, sz.mm] }
          l_b = prof.map   { |sz, ry| [fx1.mm, ry.mm, sz.mm] }
          loft_loops(grp.entities, l_a, l_m, mat, false, true)
          loft_loops(grp.entities, l_m, l_b, mat, true,  false)
        end
      else
        l1 = prof.map { |sz, ry| [fx0.mm, ry.mm, sz.mm] }
        l2 = prof.map { |sz, ry| [fx1.mm, ry.mm, sz.mm] }
        loft_loops(grp.entities, l1, l2, mat, false, false)
      end
    else
      prof = build_fluted_profile(style, fx0, fx1, y_base, y_top)
      if bevel_edge == :left || bevel_edge == :right
        b_u = [bev_u, (fx1 - fx0) * 0.35].min
        front = prof[2..-1]
        prof_b = if bevel_edge == :right
                   [[fx0, y_base], [fx1 - b_u, y_base], [fx1, nose]] + front
                 else
                   [[fx0, nose], [fx0 + b_u, y_base], [fx1, y_base]] + front
                 end
        l1 = prof_b.map { |sx, ry| [sx.mm, ry.mm, fz0.mm] }
        l2 = prof_b.map { |sx, ry| [sx.mm, ry.mm, fz1.mm] }
        loft_loops(grp.entities, l1, l2, mat, false, false)
      elsif (bevel_edge == :top || bevel_edge == :bottom) && (fz1 - fz0) > (bev_u + 10.0)
        prof_e = prof.dup
        prof_e[0] = [prof[0][0], nose]
        prof_e[1] = [prof[1][0], nose]
        if bevel_edge == :top
          zm = fz1 - bev_u
          l_a = prof.map   { |sx, ry| [sx.mm, ry.mm, fz0.mm] }
          l_m = prof.map   { |sx, ry| [sx.mm, ry.mm, zm.mm]  }
          l_b = prof_e.map { |sx, ry| [sx.mm, ry.mm, fz1.mm] }
          loft_loops(grp.entities, l_a, l_m, mat, false, true)
          loft_loops(grp.entities, l_m, l_b, mat, true,  false)
        else
          zm = fz0 + bev_u
          l_a = prof_e.map { |sx, ry| [sx.mm, ry.mm, fz0.mm] }
          l_m = prof.map   { |sx, ry| [sx.mm, ry.mm, zm.mm]  }
          l_b = prof.map   { |sx, ry| [sx.mm, ry.mm, fz1.mm] }
          loft_loops(grp.entities, l_a, l_m, mat, false, true)
          loft_loops(grp.entities, l_m, l_b, mat, true,  false)
        end
      else
        l1 = prof.map { |sx, ry| [sx.mm, ry.mm, fz0.mm] }
        l2 = prof.map { |sx, ry| [sx.mm, ry.mm, fz1.mm] }
        loft_loops(grp.entities, l1, l2, mat, false, false)
      end
    end

    if style == "3d_3d01" || style == "3d_3d03"
      grp.entities.grep(Sketchup::Edge).each do |e|
        fcs = e.faces
        next unless fcs.size == 2
        if fcs[0].normal.angle_between(fcs[1].normal) < 35.degrees
          e.soft = true; e.smooth = true
        end
      end
    end
    grp
  end

  # 3D07 Kim cuong (Diamond 3D): luoi chop kim cuong noi 4mm tren mat canh (dung PolygonMesh sieu nhanh)
  def add_diamond_relief(parent_ents, tag, mat, fx0, fx1, fz0, fz1, y_base, relief_d = 4.0)
    margin = 12.0
    ix0 = fx0 + margin; ix1 = fx1 - margin
    iz0 = fz0 + margin; iz1 = fz1 - margin
    iw = ix1 - ix0; ih = iz1 - iz0
    return if iw < 40.0 || ih < 40.0

    nx = [(iw / 65.0).round, 2].max
    nz = [(ih / 65.0).round, 2].max
    cw = iw / nx.to_f
    ch = ih / nz.to_f

    grp = parent_ents.add_group
    grp.name = "Noi_KimCuong_3D07"
    grp.layer = tag
    pm = Geom::PolygonMesh.new(nx * nz * 5, nx * nz * 4)
    nx.times do |ix|
      nz.times do |iz|
        x_a = ix0 + ix * cw; x_b = x_a + cw
        z_a = iz0 + iz * ch; z_b = z_a + ch
        xm  = (x_a + x_b) * 0.5; zm = (z_a + z_b) * 0.5
        p0 = pm.add_point([x_a.mm, y_base.mm, z_a.mm])
        p1 = pm.add_point([x_b.mm, y_base.mm, z_a.mm])
        p2 = pm.add_point([x_b.mm, y_base.mm, z_b.mm])
        p3 = pm.add_point([x_a.mm, y_base.mm, z_b.mm])
        pk = pm.add_point([xm.mm,  (y_base - relief_d).mm, zm.mm])
        pm.add_polygon(p0, p1, pk)
        pm.add_polygon(p1, p2, pk)
        pm.add_polygon(p2, p3, pk)
        pm.add_polygon(p3, p0, pk)
      end
    end
    grp.entities.fill_from_mesh(pm, false, 0)
    paint_ents(grp.entities, mat)
    grp
  end

  # 4 thanh Shaker ghep moi 45 do mat truoc (y = 0 .. relief_d), vat 45 do truc tiep thanh canh tay nam neu co!
  def bevel_rail_outer_back(rail_prof, nose = 3.0)
    rd = rail_prof.map { |p| p[1] }.max
    return rail_prof if rd <= nose + 0.2
    cut_u = rd - nose
    out = []
    rail_prof.each do |u, ry|
      if u.abs < 0.05 && (ry - rd).abs < 0.05
        out << [cut_u, rd]
        out << [0.0, nose]
      else
        out << [u, ry]
      end
    end
    out
  end

  def add_shaker_frame_rails(parent_ents, tag, mat, fx0, fx1, fz0, fz1, rail_prof, bevel_edge = nil, nose = 3.0)
    fg = parent_ents.add_group
    fg.name = "Khung_Shaker"
    fg.layer = tag
    fents = fg.entities
    b_prof = bevel_edge ? bevel_rail_outer_back(rail_prof, nose) : rail_prof

    pb = (bevel_edge == :bottom) ? b_prof : rail_prof
    gb = fents.add_group; gb.name = "Do_Duoi"; gb.layer = tag
    lb1 = pb.map { |u, ry| [(fx0 + u).mm, ry.mm, (fz0 + u).mm] }
    lb2 = pb.map { |u, ry| [(fx1 - u).mm, ry.mm, (fz0 + u).mm] }
    loft_loops(gb.entities, lb1, lb2, mat, false, false)

    pt = (bevel_edge == :top) ? b_prof : rail_prof
    gt = fents.add_group; gt.name = "Do_Tren"; gt.layer = tag
    lt1 = pt.map { |u, ry| [(fx0 + u).mm, ry.mm, (fz1 - u).mm] }
    lt2 = pt.map { |u, ry| [(fx1 - u).mm, ry.mm, (fz1 - u).mm] }
    loft_loops(gt.entities, lt1, lt2, mat, false, false)

    pl = (bevel_edge == :left) ? b_prof : rail_prof
    gl = fents.add_group; gl.name = "Do_Trai"; gl.layer = tag
    ll1 = pl.map { |u, ry| [(fx0 + u).mm, ry.mm, (fz0 + u).mm] }
    ll2 = pl.map { |u, ry| [(fx0 + u).mm, ry.mm, (fz1 - u).mm] }
    loft_loops(gl.entities, ll1, ll2, mat, false, false)

    pr = (bevel_edge == :right) ? b_prof : rail_prof
    gr = fents.add_group; gr.name = "Do_Phai"; gr.layer = tag
    lr1 = pr.map { |u, ry| [(fx1 - u).mm, ry.mm, (fz0 + u).mm] }
    lr2 = pr.map { |u, ry| [(fx1 - u).mm, ry.mm, (fz1 - u).mm] }
    loft_loops(gr.entities, lr1, lr2, mat, false, false)
    fg
  end

  # 3D18 Luxform O tram tan co dien: nan o tram cheo trong long am Shaker
  def add_luxform_diamond_bars(parent_ents, tag, mat, ix0, ix1, iz0, iz1, y_front, y_back)
    iw = ix1 - ix0; ih = iz1 - iz0
    return if iw < 60.0 || ih < 60.0
    step = [[iw, ih].min / 3.0, 75.0].max
    bw = 7.0
    grp = parent_ents.add_group
    grp.name = "Nan_OTram_3D18"
    grp.layer = tag
    ents = grp.entities

    # Cat doan thang z = +/- x + c trong hinh chu nhat [ix0..ix1] x [iz0..iz1]
    clip_diag = lambda do |slope, c|
      pts = []
      [ix0, ix1].each { |xv| zv = slope * xv + c; pts << [xv, zv] if zv >= iz0 - 0.1 && zv <= iz1 + 0.1 }
      [iz0, iz1].each { |zv| xv = (zv - c) / slope.to_f; pts << [xv, zv] if xv >= ix0 - 0.1 && xv <= ix1 + 0.1 }
      uniq = []
      pts.each { |p| uniq << p unless uniq.any? { |q| (q[0]-p[0]).abs < 0.2 && (q[1]-p[1]).abs < 0.2 } }
      (uniq.size == 2) ? uniq : nil
    end

    [1.0, -1.0].each do |slope|
      c_min = (slope > 0) ? (iz0 - ix1) : (iz0 + ix0)
      c_max = (slope > 0) ? (iz1 - ix0) : (iz1 + ix1)
      n_lines = ((c_max - c_min) / step).floor
      (1..n_lines).each do |k|
        c = c_min + k * step
        seg = clip_diag.call(slope, c)
        next unless seg
        p1, p2 = seg
        dx = p2[0] - p1[0]; dz = p2[1] - p1[1]
        ln = Math.hypot(dx, dz)
        next if ln < 20.0
        nx = -dz / ln * (bw * 0.5)
        nz =  dx / ln * (bw * 0.5)
        l1 = [
          [(p1[0] - nx).mm, y_back.mm,  (p1[1] - nz).mm],
          [(p1[0] + nx).mm, y_back.mm,  (p1[1] + nz).mm],
          [(p1[0] + nx).mm, y_front.mm, (p1[1] + nz).mm],
          [(p1[0] - nx).mm, y_front.mm, (p1[1] - nz).mm]
        ]
        l2 = [
          [(p2[0] - nx).mm, y_back.mm,  (p2[1] - nz).mm],
          [(p2[0] + nx).mm, y_back.mm,  (p2[1] + nz).mm],
          [(p2[0] + nx).mm, y_front.mm, (p2[1] + nz).mm],
          [(p2[0] - nx).mm, y_front.mm, (p2[1] - nz).mm]
        ]
        loft_loops(ents, l1, l2, mat, false, false)
      end
    end
    grp
  end

  def add_wood_door(parent_ents, name, tags, mats, side, wood_style, px, py, pz, w, h, d_canh, ang_deg, hien_bl, hinge_zs, cfg = nil)
    return if w <= 10.0 || h <= 10.0
    cfg ||= DEFAULTS
    loai_canh = cfg["n01_loai_canh"].to_i
    is_go_cn  = (loai_canh == 1 || loai_canh == 2)
    he_tu     = cfg["a02_he_tu"].to_i
    chieu     = cfg["n03_chieu_tay"].to_i
    h_edge    = resolve_handle_edge(side, he_tu, chieu)
    h_edge    = :top if side == :drawer && (h_edge == :left || h_edge == :right)

    face_style = if is_go_cn
                   cfg["w05_bien_dang"].to_s
                 elsif wood_style == :pano
                   "shaker_skd_c"
                 else
                   "solid"
                 end
    face_style = "solid" if face_style.empty?

    tay_go = if is_go_cn
               cfg["w07_tay_go"].to_s
             elsif wood_style == :bevel
               "bevel_k"
             else
               "standard"
             end
    tay_go = "standard" if tay_go.empty?

    is_alu_cj = is_go_cn && (tay_go == "alu_c" || tay_go == "alu_j")
    is_int_h  = %w[bevel_k j_direct u_direct z_direct uj_direct uju_direct].include?(tay_go)
    cj_h      = [[cfg["n16_cao_cj"].to_f, 10.0].max, 120.0].min
    horiz_3d  = (cfg["w06_huong_soc"].to_i == 2)

    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tags["04_Canh_Go"]
    ents = grp.entities

    x0  = (side == :right) ? -w : 0.0
    in_t = (is_alu_cj && h_edge == :top)    ? cj_h : 0.0
    in_b = (is_alu_cj && h_edge == :bottom) ? cj_h : 0.0
    in_l = (is_alu_cj && h_edge == :left)   ? cj_h : 0.0
    in_r = (is_alu_cj && h_edge == :right)  ? cj_h : 0.0

    fx0 = x0 + in_l
    fx1 = x0 + w - in_r
    fz0 = in_b
    fz1 = h - in_t
    fw  = fx1 - fx0
    fh  = fz1 - fz0
    return grp if fw <= 20.0 || fh <= 20.0

    # --- A. DUNG THAN CANH GO THEO BIEN DANG MAT CANH & TAY AM LIEN CANH ---
    cup_target_ents = nil
    cup_depth = 12.0

    if face_style == "solid"
      pan = ents.add_group
      pan.name = "Tam_Go"
      pan.layer = tags["04_Canh_Go"]
      if is_int_h
        span = (h_edge == :top || h_edge == :bottom) ? fh : fw
        prof = wood_edge_handle_profile(tay_go, span, d_canh)
        extrude_edge_profile(pan.entities, prof, h_edge, fx0, fx1, fz0, fz1, mats[:canh], true)
      else
        f = pan.entities.add_face([[fx0.mm,0,fz0.mm],[fx1.mm,0,fz0.mm],[fx1.mm,d_canh.mm,fz0.mm],[fx0.mm,d_canh.mm,fz0.mm]])
        if f; f.reverse! if f.normal.z < 0; f.pushpull(fh.mm); paint_ents(pan.entities, mats[:canh]); end
      end
      cup_target_ents = pan.entities
    elsif face_style == "glass_wood" && fw > 110.0 && fh > 110.0
      # Khung go ghep moi 45 do (ban 50mm) + kinh cuong luc 5mm o giua
      # Neu la vat 45 (bevel_k): vat truc tiep thanh do go canh tay nam, KHONG ve them dai dat len!
      is_direct_bevel = (tay_go == "bevel_k")
      bh = (is_int_h && !is_direct_bevel) ? wood_edge_handle_band(tay_go, d_canh) : 0.0
      bx0, bx1, bz0, bz1 = fx0, fx1, fz0, fz1
      if bh > 1.0 && ((h_edge == :top || h_edge == :bottom) ? fh : fw) > (bh + 110.0)
        h_pan = ents.add_group; h_pan.name = "BienDang_TayAm"; h_pan.layer = tags["04_Canh_Go"]
        prof_h = wood_edge_handle_profile(tay_go, bh, d_canh)
        case h_edge
        when :top    then extrude_edge_profile(h_pan.entities, prof_h, :top,    fx0, fx1, fz1 - bh, fz1, mats[:canh], true); bz1 = fz1 - bh
        when :bottom then extrude_edge_profile(h_pan.entities, prof_h, :bottom, fx0, fx1, fz0, fz0 + bh, mats[:canh], true); bz0 = fz0 + bh
        when :left   then extrude_edge_profile(h_pan.entities, prof_h, :left,   fx0, fx0 + bh, fz0, fz1, mats[:canh], true); bx0 = fx0 + bh
        when :right  then extrude_edge_profile(h_pan.entities, prof_h, :right,  fx1 - bh, fx1, fz0, fz1, mats[:canh], true); bx1 = fx1 - bh
        end
      end

      rw = 50.0
      gw_prof   = [[0.0,0.0],[rw,0.0],[rw,5.0],[rw-6.0,5.0],[rw-6.0,11.0],[rw,11.0],[rw,d_canh],[0.0,d_canh]]
      gw_prof_b = is_direct_bevel ? [[0.0,0.0],[rw,0.0],[rw,5.0],[rw-6.0,5.0],[rw-6.0,11.0],[rw,11.0],[rw,d_canh],[d_canh-3.0,d_canh],[0.0,3.0]] : gw_prof
      fg = ents.add_group; fg.name = "Khung_Go_Kinh"; fg.layer = tags["04_Canh_Go"]
      fents = fg.entities

      pb = (is_direct_bevel && h_edge == :bottom) ? gw_prof_b : gw_prof
      gb = fents.add_group; gb.name = "Do_Duoi"; gb.layer = tags["04_Canh_Go"]
      loft_loops(gb.entities, pb.map { |u, ry| [(bx0+u).mm, ry.mm, (bz0+u).mm] }, pb.map { |u, ry| [(bx1-u).mm, ry.mm, (bz0+u).mm] }, mats[:canh], false, false)
      pt = (is_direct_bevel && h_edge == :top) ? gw_prof_b : gw_prof
      gt = fents.add_group; gt.name = "Do_Tren"; gt.layer = tags["04_Canh_Go"]
      loft_loops(gt.entities, pt.map { |u, ry| [(bx0+u).mm, ry.mm, (bz1-u).mm] }, pt.map { |u, ry| [(bx1-u).mm, ry.mm, (bz1-u).mm] }, mats[:canh], false, false)
      pl = (is_direct_bevel && h_edge == :left) ? gw_prof_b : gw_prof
      gl = fents.add_group; gl.name = "Do_Trai"; gl.layer = tags["04_Canh_Go"]
      loft_loops(gl.entities, pl.map { |u, ry| [(bx0+u).mm, ry.mm, (bz0+u).mm] }, pl.map { |u, ry| [(bx0+u).mm, ry.mm, (bz1-u).mm] }, mats[:canh], false, false)
      pr = (is_direct_bevel && h_edge == :right) ? gw_prof_b : gw_prof
      gr = fents.add_group; gr.name = "Do_Phai"; gr.layer = tags["04_Canh_Go"]
      loft_loops(gr.entities, pr.map { |u, ry| [(bx1-u).mm, ry.mm, (bz0+u).mm] }, pr.map { |u, ry| [(bx1-u).mm, ry.mm, (bz1-u).mm] }, mats[:canh], false, false)

      gw_w = (bx1 - bx0) - 2.0 * (rw - 5.0)
      gw_h = (bz1 - bz0) - 2.0 * (rw - 5.0)
      if gw_w > 10.0 && gw_h > 10.0
        gx0_w = bx0 + rw - 5.0; gz0_w = bz0 + rw - 5.0
        gkw = add_box(ents, "Tam_Kinh_CanhGo", tags["04_Canh_Kinh"], mats[:kinh_canh], gx0_w, 5.5, gz0_w, gw_w, 5.0, gw_h)
        tag_glass_bom(gkw, "Canh_Go_Kinh", bx1 - bx0, bz1 - bz0, 2.0 * (rw - 5.0), gw_w, gw_h, 5.0, mats[:kinh_canh])
        if cfg["n45_kinh_son_vien"].to_i == 1
          add_glass_painted_border_3d(ents, tags["04_Canh_Kinh"], mats[:kinh_son_vien], gx0_w, gx0_w + gw_w, 10.5, gz0_w, gz0_w + gw_h, cfg["n46_rong_son_vien"])
        end
      end
      cup_target_ents = (side == :left) ? gl.entities : gr.entities
    else
      # Nhom Shaker SKD (9 kieu) & 3D / Luxform (11 kieu):
      # + Neu la vat 45 (bevel_k): VAT TRUC TIEP VAO THAN TAM (giu nguyen bien dang 3D/Shaker den sat mep, KHONG dat them dai 45 len tren!).
      # + Neu la tay am LL 1D (J/U/Z/UJ/UJU): tao vung phang tay am LL 1D dung chuan An Cuong phia canh mo.
      is_direct_bevel = (tay_go == "bevel_k")
      bh = (is_int_h && !is_direct_bevel) ? wood_edge_handle_band(tay_go, d_canh) : 0.0
      bx0, bx1, bz0, bz1 = fx0, fx1, fz0, fz1
      span_main = (h_edge == :top || h_edge == :bottom) ? fh : fw
      if bh > 1.0 && span_main > (bh + 60.0)
        h_pan = ents.add_group; h_pan.name = "BienDang_TayAm"; h_pan.layer = tags["04_Canh_Go"]
        prof_h = wood_edge_handle_profile(tay_go, bh, d_canh)
        case h_edge
        when :top    then extrude_edge_profile(h_pan.entities, prof_h, :top,    fx0, fx1, fz1 - bh, fz1, mats[:canh], true); bz1 = fz1 - bh
        when :bottom then extrude_edge_profile(h_pan.entities, prof_h, :bottom, fx0, fx1, fz0, fz0 + bh, mats[:canh], true); bz0 = fz0 + bh
        when :left   then extrude_edge_profile(h_pan.entities, prof_h, :left,   fx0, fx0 + bh, fz0, fz1, mats[:canh], true); bx0 = fx0 + bh
        when :right  then extrude_edge_profile(h_pan.entities, prof_h, :right,  fx1 - bh, fx1, fz0, fz1, mats[:canh], true); bx1 = fx1 - bh
        end
      end
      bw = bx1 - bx0; bh_body = bz1 - bz0

      if WOOD_SHAKER_SPECS.key?(face_style) && bw > 40.0 && bh_body > 40.0
        rw_nom, rd_nom, rprof_nom = WOOD_SHAKER_SPECS[face_style]
        scale_r = [1.0, (bw * 0.42) / rw_nom, (bh_body * 0.42) / rw_nom].min
        rw = rw_nom * scale_r
        rd = [rd_nom, d_canh - 8.0].min
        rprof = rprof_nom.map { |u, ry| [u * scale_r, ry * (rd / rd_nom)] }
        d_back = d_canh - rd

        # 1) Tam nen phia sau (y = rd .. d_canh): neu bevel_k thi vat cheo 45 do lien mach voi do Shaker!
        if is_direct_bevel
          nose_s = 3.0
          u_top  = [rd - nose_s, 0.0].max
          u_bot  = [d_canh - nose_s, u_top + 1.0].max
          sp_b   = (h_edge == :top || h_edge == :bottom) ? bh_body : bw
          back_grp = ents.add_group; back_grp.name = "Tam_Nen_Canh"; back_grp.layer = tags["04_Canh_Go"]
          prof_bk  = [[u_top, rd], [u_bot, d_canh], [sp_b, d_canh], [sp_b, rd]]
          extrude_edge_profile(back_grp.entities, prof_bk, h_edge, bx0, bx1, bz0, bz1, mats[:canh], false)
        else
          back_grp = add_box(ents, "Tam_Nen_Canh", tags["04_Canh_Go"], mats[:canh], bx0, rd, bz0, bw, d_back, bh_body)
        end

        # 2) Khung Shaker 4 thanh ghep moi 45 do (vat luon mep sau thanh do canh tay nam neu bevel_k!)
        add_shaker_frame_rails(ents, tags["04_Canh_Go"], mats[:canh], bx0, bx1, bz0, bz1, rprof, is_direct_bevel ? h_edge : nil, 3.0)

        # 3) Hoa tiet long am rieng cho 3D13 / 3D18 / 3D19
        ix0 = bx0 + rw; ix1 = bx1 - rw
        iz0 = bz0 + rw; iz1 = bz1 - rw
        if face_style == "3d_3d13" && (ix1 - ix0) > 25.0 && (iz1 - iz0) > 25.0
          add_fluted_slab(ents, "Long_Soc_3D13", tags["04_Canh_Go"], mats[:canh], ix0, ix1, iz0, iz1, rd - 3.5, rd, "3d_3d13", horiz_3d, nil)
        elsif face_style == "3d_3d18" && (ix1 - ix0) > 60.0 && (iz1 - iz0) > 60.0
          add_luxform_diamond_bars(ents, tags["04_Canh_Go"], mats[:canh], ix0, ix1, iz0, iz1, rd - 3.5, rd)
        elsif face_style == "3d_3d19" && (ix1 - ix0) > 40.0 && (iz1 - iz0) > 40.0
          mg = 6.0; bv = [18.0, (ix1 - ix0) * 0.22, (iz1 - iz0) * 0.22].min
          rp = ents.add_group; rp.name = "Huynh_Noi_3D19"; rp.layer = tags["04_Canh_Go"]
          lb = [[(ix0+mg).mm, rd.mm, (iz0+mg).mm], [(ix1-mg).mm, rd.mm, (iz0+mg).mm], [(ix1-mg).mm, rd.mm, (iz1-mg).mm], [(ix0+mg).mm, rd.mm, (iz1-mg).mm]]
          lf = [[(ix0+mg+bv).mm, 1.0.mm, (iz0+mg+bv).mm], [(ix1-mg-bv).mm, 1.0.mm, (iz0+mg+bv).mm], [(ix1-mg-bv).mm, 1.0.mm, (iz1-mg-bv).mm], [(ix0+mg+bv).mm, 1.0.mm, (iz1-mg-bv).mm]]
          loft_loops(rp.entities, lb, lf, mats[:canh], false, false)
        end

        cup_target_ents = back_grp ? back_grp.entities : nil
        cup_depth = [13.0, d_back - 0.8].min
      elsif face_style == "3d_3d07" && bw > 40.0 && bh_body > 40.0
        rd = 4.0; d_back = d_canh - rd
        if is_direct_bevel
          sp_b = (h_edge == :top || h_edge == :bottom) ? bh_body : bw
          back_grp = ents.add_group; back_grp.name = "Tam_Nen_3D07"; back_grp.layer = tags["04_Canh_Go"]
          prof_bk  = [[0.0, rd], [d_back, d_canh], [sp_b, d_canh], [sp_b, rd]]
          extrude_edge_profile(back_grp.entities, prof_bk, h_edge, bx0, bx1, bz0, bz1, mats[:canh], false)
        else
          back_grp = add_box(ents, "Tam_Nen_3D07", tags["04_Canh_Go"], mats[:canh], bx0, rd, bz0, bw, d_back, bh_body)
        end
        add_diamond_relief(ents, tags["04_Canh_Go"], mats[:canh], bx0, bx1, bz0, bz1, rd, rd)
        cup_target_ents = back_grp ? back_grp.entities : nil
        cup_depth = [13.0, d_back - 0.8].min
      elsif %w[3d_3d01 3d_3d02 3d_3d03 3d_3d04 3d_3d05 3d_3d08].include?(face_style) && bw > 20.0 && bh_body > 20.0
        # Vat 45 do truc tiep vao chinh tam 3D soc/song -- 1 khoi lien mach duy nhat!
        fl_grp = add_fluted_slab(ents, "Canh_3D_#{face_style}", tags["04_Canh_Go"], mats[:canh], bx0, bx1, bz0, bz1, 0.0, d_canh, face_style, horiz_3d, is_direct_bevel ? h_edge : nil)
        cup_target_ents = fl_grp ? fl_grp.entities : nil
        cup_depth = [13.0, d_canh - 5.0].min
      else
        if is_direct_bevel
          pan = ents.add_group; pan.name = "Tam_Go"; pan.layer = tags["04_Canh_Go"]
          span_f = (h_edge == :top || h_edge == :bottom) ? bh_body : bw
          extrude_edge_profile(pan.entities, wood_edge_handle_profile("bevel_k", span_f, d_canh), h_edge, bx0, bx1, bz0, bz1, mats[:canh], false)
          cup_target_ents = pan.entities
        else
          pan = add_box(ents, "Tam_Go", tags["04_Canh_Go"], mats[:canh], bx0, 0.0, bz0, bw, d_canh, bh_body)
          cup_target_ents = pan ? pan.entities : nil
        end
      end
    end

    # --- B. TAY NHOM AM C / J AN CUONG CHO CANH GO CONG NGHIEP ---
    if is_alu_cj
      raw_p = (tay_go == "alu_c") ? prof_c_for(cj_h, d_canh) : prof_j_for(cj_h, d_canh)
      h_grp = ents.add_group
      h_grp.name = (tay_go == "alu_c") ? "Tay_Nhom_C_AnCuong" : "Tay_Nhom_J_AnCuong"
      h_grp.layer = tags["04_Tay_Nam_CJ"]

      flip_u  = (h_edge == :bottom || h_edge == :left)
      prof_h  = flip_u ? raw_p.map { |u, v| [cj_h - u, v] }.reverse : raw_p
      y_shift = (tay_go == "alu_c") ? -2.0 : 0.0
      if h_edge == :top || h_edge == :bottom
        z_off = (h_edge == :top) ? (h - cj_h) : 0.0
        l1 = prof_h.map { |u, v| [x0.mm,       (v + y_shift).mm, (z_off + u).mm] }
        l2 = prof_h.map { |u, v| [(x0 + w).mm, (v + y_shift).mm, (z_off + u).mm] }
      else
        x_off = (h_edge == :right) ? (x0 + w - cj_h) : x0
        l1 = prof_h.map { |u, v| [(x_off + u).mm, (v + y_shift).mm, 0.mm] }
        l2 = prof_h.map { |u, v| [(x_off + u).mm, (v + y_shift).mm, h.mm] }
      end
      loft_loops(h_grp.entities, l1, l2, mats[:cj_tay], false, false)
    end

    # --- C. KHOET CHEN BAN LE CNC MAT SAU (y = d_canh) — BLUM (45/9.5 • sau 13mm) / HAFELE (48/6.0 • sau 12mm) ---
    if hien_bl && side != :drawer && cup_target_ents
      hspec = resolve_hinge_brand_spec(cfg)
      cup_d_cap = (cup_depth <= 12.01 && d_canh >= 16.0 && !WOOD_SHAKER_SPECS.key?(face_style) && face_style != "3d_3d07") ? [d_canh - 4.0, 13.0].min : cup_depth
      d_cup_eff = [hspec[:cup_depth], cup_d_cap].min
      cx = (side == :left) ? (fx0 + hspec[:cup_k]) : (fx1 - hspec[:cup_k])
      vx = (side == :left) ? (fx0 + hspec[:cup_k] + hspec[:screw_offset]) : (fx1 - hspec[:cup_k] - hspec[:screw_offset])
      hinge_zs.each do |zh|
        next if zh < (fz0 + 30.0) || zh > (fz1 - 30.0)
        carve_circle_on_back(cup_target_ents, cx, d_canh, zh, hspec[:cup_r], d_cup_eff, 24, mats[:cup_cnc])
        carve_circle_on_back(cup_target_ents, vx, d_canh, zh - hspec[:screw_half], 2.2, [10.0, d_cup_eff].min, 12, mats[:cup_cnc])
        carve_circle_on_back(cup_target_ents, vx, d_canh, zh + hspec[:screw_half], 2.2, [10.0, d_cup_eff].min, 12, mats[:cup_cnc])
      end
    end

    # --- D. KY HIEU NET DUT CHIEU MO CANH 3D (TUY CHON BAT/TAT — TAG 04_Ky_Hieu_Chieu_Canh) ---
    if cfg["n44_hien_net_dut_canh"].to_i == 1
      swing_sym = (name.to_s =~ /Lat|BlumHF|Flip/i) ? :lift_up : side
      add_door_swing_3d_overlay(ents, tags["04_Ky_Hieu_Chieu_Canh"], mats[:net_dut_canh], swing_sym, x0, x0 + w, 0.0, 0.0, h)
    end

    tr = Geom::Transformation.translation([px.mm, py.mm, pz.mm])
    if side == :left && ang_deg.abs > 0.01
      tr = tr * Geom::Transformation.rotation([0,0,0], [0,0,1], -ang_deg.degrees)
    elsif side == :right && ang_deg.abs > 0.01
      tr = tr * Geom::Transformation.rotation([0,0,0], [0,0,1], ang_deg.degrees)
    end
    grp.transformation = tr
    grp
  end

  # ---------------- 4. CANH KINH (4 THANH CAT 45 LIEN + DUC CHEN THAT + TAM KINH RIENG + TAY C/J/CNC) ----------------
  def resolve_handle_edge(side, he_tu, chieu_tay)
    return :top    if chieu_tay == 1
    return :bottom if chieu_tay == 2
    return :left   if chieu_tay == 3
    return :right  if chieu_tay == 4
    if chieu_tay == 5
      return :right if side == :left
      return :left  if side == :right
      return :top
    end
    return :bottom if he_tu == 2
    if he_tu == 3 && side != :drawer
      return (side == :left) ? :right : :left
    end
    :top
  end

  def add_glass_door(parent_ents, name, tags, mats, side, p_w, px, py, pz, w, h, ang_deg, cfg, hinge_zs)
    return if w <= 40.0 || h <= 40.0
    loai_canh = cfg["n01_loai_canh"].to_i
    is_ck53   = (loai_canh == 4 || p_w >= 50.0)
    is_bv_ext = (loai_canh == 8)
    rim_in    = cfg["n22_vien_kinh"].to_f

    if is_ck53
      rim_eff = [[rim_in, 0.0].max, 25.0].min
      profile = profile_53_for(rim_eff)
      d_frame = 18.0
      p_w_eff = 53.0
      g_off   = rim_eff
    elsif is_bv_ext
      rim_eff = (rim_in > 0.5) ? rim_in : 10.0
      fw_in   = [cfg["n23_rong_khung_bv"].to_f, 16.0].max
      fd_in   = [cfg["n24_day_khung_bv"].to_f, 16.0].max
      profile, g_off_auto, p_w_eff, d_frame = profile_bovien_for(rim_eff, fw_in, fd_in)
      tru_20 = cfg["n25_tru_kinh_20"].to_f
      g_off  = (tru_20 > 0.01) ? (tru_20 / 2.0) : g_off_auto
    else
      rim_eff = (rim_in > 0.5) ? rim_in : 5.0
      profile, g_off_auto, p_w_eff, d_frame = profile_bovien_for(rim_eff, 20.0, 20.0)
      tru_20 = cfg["n25_tru_kinh_20"].to_f
      g_off  = (tru_20 > 0.01) ? (tru_20 / 2.0) : g_off_auto
    end

    tay_nam = cfg["n02_tay_nam"].to_i
    he_tu   = cfg["a02_he_tu"].to_i
    chieu   = cfg["n03_chieu_tay"].to_i
    dk      = [cfg["n05_day_kinh"].to_f, 3.0].max
    hien_bl = (cfg["n08_bl_hien"].to_i == 1)

    is_cj  = is_ck53 && (tay_nam == 3 || tay_nam == 4)
    cj_h   = is_ck53 ? [[cfg["n16_cao_cj"].to_f, 10.0].max, 120.0].min : 22.0
    h_edge = resolve_handle_edge(side, he_tu, chieu)
    in_t   = (is_cj && h_edge == :top)    ? cj_h : 0.0
    in_b   = (is_cj && h_edge == :bottom) ? cj_h : 0.0
    in_l   = (is_cj && h_edge == :left)   ? cj_h : 0.0
    in_r   = (is_cj && h_edge == :right)  ? cj_h : 0.0

    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tags["04_Canh_Nhom"]
    ents = grp.entities

    x0  = (side == :right) ? -w : 0.0
    fx0 = x0 + in_l
    fx1 = x0 + w - in_r
    fz0 = in_b
    fz1 = h - in_t
    fw  = fx1 - fx0
    fh  = fz1 - fz0
    return grp if fw <= 20.0 || fh <= 20.0

    # --- A. KHUNG NHOM 4 THANH CAT VAT 45 DO LIEN MACH ---
    frame_grp = ents.add_group
    frame_grp.name = "Khung_Nhom"
    frame_grp.layer = tags["04_Canh_Nhom"]
    fents = frame_grp.entities

    g_bot = fents.add_group; g_bot.name = "Thanh_Duoi"; g_bot.layer = tags["04_Canh_Nhom"]
    lb1 = profile.map { |u, v| [(fx0 + u).mm, (d_frame - v).mm, (fz0 + u).mm] }
    lb2 = profile.map { |u, v| [(fx1 - u).mm, (d_frame - v).mm, (fz0 + u).mm] }
    loft_loops(g_bot.entities, lb1, lb2, mats[:nhom], false, false)

    g_top = fents.add_group; g_top.name = "Thanh_Tren"; g_top.layer = tags["04_Canh_Nhom"]
    lt1 = profile.map { |u, v| [(fx0 + u).mm, (d_frame - v).mm, (fz1 - u).mm] }
    lt2 = profile.map { |u, v| [(fx1 - u).mm, (d_frame - v).mm, (fz1 - u).mm] }
    loft_loops(g_top.entities, lt1, lt2, mats[:nhom], false, false)

    g_left = fents.add_group; g_left.name = "Thanh_Trai"; g_left.layer = tags["04_Canh_Nhom"]
    ll1 = profile.map { |u, v| [(fx0 + u).mm, (d_frame - v).mm, (fz0 + u).mm] }
    ll2 = profile.map { |u, v| [(fx0 + u).mm, (d_frame - v).mm, (fz1 - u).mm] }
    loft_loops(g_left.entities, ll1, ll2, mats[:nhom], false, false)

    g_right = fents.add_group; g_right.name = "Thanh_Phai"; g_right.layer = tags["04_Canh_Nhom"]
    lr1 = profile.map { |u, v| [(fx1 - u).mm, (d_frame - v).mm, (fz0 + u).mm] }
    lr2 = profile.map { |u, v| [(fx1 - u).mm, (d_frame - v).mm, (fz1 - u).mm] }
    loft_loops(g_right.entities, lr1, lr2, mats[:nhom], false, false)

    if hien_bl && side != :drawer
      narrow = !is_ck53 && p_w_eff < 40.0
      hspec  = resolve_hinge_brand_spec(cfg)
      r_cup  = narrow ? 7.5  : hspec[:cup_r]
      d_cup  = narrow ? [11.5, d_frame - 8.0].min : [hspec[:cup_depth], d_frame - 4.0].min
      u_cup  = narrow ? [p_w_eff * 0.5, 10.0].max : hspec[:cup_k]
      z_vit  = narrow ? 18.0 : hspec[:screw_half]
      r_vit  = narrow ? 2.0  : 2.2
      u_vit  = narrow ? u_cup : (hspec[:cup_k] + hspec[:screw_offset])
      if side == :left
        target_ents = g_left.entities
        cx = fx0 + u_cup; vx = fx0 + u_vit
      else
        target_ents = g_right.entities
        cx = fx1 - u_cup; vx = fx1 - u_vit
      end
      hinge_zs.each do |zh|
        next if zh < (fz0 + p_w_eff + 20.0) || zh > (fz1 - p_w_eff - 20.0)
        carve_circle_on_back(target_ents, cx, d_frame, zh, r_cup, d_cup, 24, mats[:cup_cnc])
        carve_circle_on_back(target_ents, vx, d_frame, zh - z_vit, r_vit, [10.0, d_cup].min, 12, mats[:cup_cnc])
        carve_circle_on_back(target_ents, vx, d_frame, zh + z_vit, r_vit, [10.0, d_cup].min, 12, mats[:cup_cnc])
      end
    end

    # --- B. TAM KINH RIENG (TU DONG CHAY THEO DO DAY VIEN BO KINH n22_vien_kinh + SON VIEN CHE KHUNG) ---
    mat_k = mats[:kinh_canh]
    son_vien_on = (cfg["n45_kinh_son_vien"].to_i == 1)
    son_vien_w  = cfg["n46_rong_son_vien"].to_f
    if is_ck53
      gw = fw - 2.0 * g_off; gh = fh - 2.0 * g_off
      if gw > 10.0 && gh > 10.0
        g_kinh = ents.add_group
        g_kinh.name = "Tam_Kinh"
        g_kinh.layer = tags["04_Canh_Kinh"]
        gx0 = fx0 + g_off; gx1 = fx1 - g_off
        gz0 = fz0 + g_off; gz1 = fz1 - g_off
        y_back  = 2.0
        y_front = 2.0 - dk
        y_mid   = y_front + 2.0
        b = [2.0, gw * 0.2, gh * 0.2].min
        l_back  = [[gx0.mm,y_back.mm,gz0.mm],[gx1.mm,y_back.mm,gz0.mm],[gx1.mm,y_back.mm,gz1.mm],[gx0.mm,y_back.mm,gz1.mm]]
        l_mid   = [[gx0.mm,y_mid.mm,gz0.mm], [gx1.mm,y_mid.mm,gz0.mm], [gx1.mm,y_mid.mm,gz1.mm], [gx0.mm,y_mid.mm,gz1.mm]]
        l_front = [[(gx0+b).mm,y_front.mm,(gz0+b).mm],[(gx1-b).mm,y_front.mm,(gz0+b).mm],[(gx1-b).mm,y_front.mm,(gz1-b).mm],[(gx0+b).mm,y_front.mm,(gz1-b).mm]]
        loft_loops(g_kinh.entities, l_back, l_mid,   mat_k, false, true)
        loft_loops(g_kinh.entities, l_mid,  l_front, mat_k, true,  false)
        tag_glass_bom(g_kinh, "Canh_Kinh_53", fw, fh, 2.0 * g_off, gw, gh, dk, mat_k)
        if son_vien_on
          add_glass_painted_border_3d(ents, tags["04_Canh_Kinh"], mats[:kinh_son_vien], gx0, gx1, y_back, gz0, gz1, son_vien_w)
        end
      end
    else
      gw = fw - 2.0 * g_off; gh = fh - 2.0 * g_off
      if gw > 10.0 && gh > 10.0
        dk_eff = [dk, 6.0].min
        gx0 = fx0 + g_off; gz0 = fz0 + g_off
        gk20 = add_box(ents, "Tam_Kinh", tags["04_Canh_Kinh"], mat_k, gx0, 1.0, gz0, gw, dk_eff, gh)
        tag_glass_bom(gk20, (is_bv_ext ? "Canh_Kinh_BoVien" : "Canh_Kinh_20x20"), fw, fh, 2.0 * g_off, gw, gh, dk_eff, mat_k)
        if son_vien_on
          add_glass_painted_border_3d(ents, tags["04_Canh_Kinh"], mats[:kinh_son_vien], gx0, gx0 + gw, 1.0 + dk_eff, gz0, gz0 + gh, son_vien_w)
        end
      end
    end

    # --- C. TAY NAM AM C (3) HOAC TAY NAM AM J (4) - CHAY XUYEN SUOT 100% ---
    if is_cj
      raw_p = (tay_nam == 3) ? prof_c_for(cj_h, d_frame) : prof_j_for(cj_h, d_frame)
      h_grp = ents.add_group
      h_grp.name = (tay_nam == 3) ? "Tay_Nam_Am_C" : "Tay_Nam_Am_J"
      h_grp.layer = tags["04_Tay_Nam_CJ"]

      flip_u = (h_edge == :bottom || h_edge == :left)
      prof_h = flip_u ? raw_p.map { |u, v| [cj_h - u, v] }.reverse : raw_p
      y_shift = (is_ck53 && tay_nam == 3) ? -2.0 : 0.0
      if h_edge == :top || h_edge == :bottom
        z_off = (h_edge == :top) ? (h - cj_h) : 0.0
        l1 = prof_h.map { |u, v| [x0.mm,       (v + y_shift).mm, (z_off + u).mm] }
        l2 = prof_h.map { |u, v| [(x0 + w).mm, (v + y_shift).mm, (z_off + u).mm] }
      else
        x_off = (h_edge == :right) ? (x0 + w - cj_h) : x0
        l1 = prof_h.map { |u, v| [(x_off + u).mm, (v + y_shift).mm, 0.mm] }
        l2 = prof_h.map { |u, v| [(x_off + u).mm, (v + y_shift).mm, h.mm] }
      end
      loft_loops(h_grp.entities, l1, l2, mats[:cj_tay], false, false)
    end

    # --- D. TAY DUONG CNC BAN 53MM (KHOI 3D VAT 2 DAU CHUAN, CHIA GIUA KHUNG NHOM) ---
    if is_ck53 && tay_nam == 6
      cnc_edge = (side == :drawer && (h_edge == :left || h_edge == :right)) ? :top : h_edge
      add_cnc53_handle(ents, tags["04_Tay_Nam_CNC"], mats[:cnc_tay], cnc_edge, x0, w, h, cfg["n17_loai_tay_cnc"].to_i)
    end

    # --- E. TAY NAM HE BO VIEN (20x20 & BO VIEN MO RONG: CHI CO TAY NAM VUONG & TAY NAM VAT) ---
    if !is_ck53
      tay_20 = cfg["n18_tay_ck20"].to_i
      if tay_20 == 1 || tay_20 == 2
        h20_edge = (side == :drawer && (h_edge == :left || h_edge == :right)) ? :top : h_edge
        edge_len = (h20_edge == :top || h20_edge == :bottom) ? w : h
        if tay_20 == 1
          kieu_v = cfg["n19_kieu_tay_vuong_20"].to_i
          if edge_len > 1000.0 && kieu_v == 1
            t_len = [[1100.0, edge_len - 100.0].min, 200.0].max
            t_off = 100.0
          else
            t_len = [[200.0, [edge_len - 10.0, 60.0].max].min, 60.0].max
            t_off = (edge_len - t_len) / 2.0
          end
          add_square20_handle(ents, tags["04_Tay_Nam_CNC"], mats[:cnc_tay], h20_edge, x0, w, h, t_off, t_len)
        else
          if edge_len > 1000.0
            t_len = [[1100.0, edge_len - 100.0].min, 250.0].max
            add_cnc53_handle(ents, tags["04_Tay_Nam_CNC"], mats[:cnc_tay], h20_edge, x0, w, h, 0, 100.0, t_len, "Tay_Vat_20")
          else
            t_len = [[250.0, [edge_len - 16.0, 80.0].max].min, 80.0].max
            add_cnc53_handle(ents, tags["04_Tay_Nam_CNC"], mats[:cnc_tay], h20_edge, x0, w, h, 0, nil, t_len, "Tay_Vat_20")
          end
        end
      end
    end

    # --- F. KY HIEU NET DUT CHIEU MO CANH 3D (TUY CHON BAT/TAT — TAG 04_Ky_Hieu_Chieu_Canh) ---
    if cfg["n44_hien_net_dut_canh"].to_i == 1
      swing_sym   = (name.to_s =~ /Lat|BlumHF|Flip/i) ? :lift_up : side
      y_sym_front = is_ck53 ? (2.0 - dk) : 0.0
      add_door_swing_3d_overlay(ents, tags["04_Ky_Hieu_Chieu_Canh"], mats[:net_dut_canh], swing_sym, x0, x0 + w, y_sym_front, 0.0, h)
    end

    tr = Geom::Transformation.translation([px.mm, py.mm, pz.mm])
    if side == :left && ang_deg.abs > 0.01
      tr = tr * Geom::Transformation.rotation([0,0,0], [0,0,1], -ang_deg.degrees)
    elsif side == :right && ang_deg.abs > 0.01
      tr = tr * Geom::Transformation.rotation([0,0,0], [0,0,1], ang_deg.degrees)
    end
    grp.transformation = tr
    grp
  end

  # ---------------- 4b. BO KHOET LO 3D THAT (HOI / HAU / DAY / NOC - GIONG CAD 2D NB) ----------------
  def parse_cutouts(raw_str)
    return [] if raw_str.nil? || raw_str.to_s.strip.empty?
    arr = JSON.parse(raw_str.to_s)
    arr.is_a?(Array) ? arr.select { |h| h.is_a?(Hash) } : []
  rescue
    []
  end

  # Khoet lo xuyen thung 3D truc tiep tren khoi tam go/inox (Ho tro Chu nhat, Tron, va Khuyet goc / Hop KT)
  # Day/Noc: axis = :z | Hau: axis = :y | Hoi: axis = :x
  def carve_panel_cutouts(grp, axis, fixed_coord, thickness_mm, u0, u1, v0, v1, holes, mat_wall = nil)
    return if grp.nil? || !grp.valid? || holes.nil? || holes.empty? || thickness_mm <= 0.5
    ents = grp.entities
    u_len = u1 - u0
    v_len = v1 - v0
    return if u_len < 20.0 || v_len < 20.0

    in_vec = case axis
             when :x then Geom::Vector3d.new(1, 0, 0)
             when :y then Geom::Vector3d.new(0, 1, 0)
             else         Geom::Vector3d.new(0, 0, 1)
             end
    pt3 = lambda do |u, v|
      case axis
      when :x then Geom::Point3d.new(fixed_coord.mm, u.mm, v.mm)
      when :y then Geom::Point3d.new(u.mm, fixed_coord.mm, v.mm)
      else         Geom::Point3d.new(u.mm, v.mm, fixed_coord.mm)
      end
    end
    face_uv_center = lambda do |fc|
      c = fc.bounds.center
      case axis
      when :x then [c.x.to_mm, c.y.to_mm, c.z.to_mm]
      when :y then [c.y.to_mm, c.x.to_mm, c.z.to_mm]
      else         [c.z.to_mm, c.x.to_mm, c.y.to_mm]
      end
    end
    find_subface_in_box = lambda do |ru0, ru1, rv0, rv1|
      target_u = (ru0 + ru1) * 0.5
      target_v = (rv0 + rv1) * 0.5
      want_u   = ru1 - ru0
      want_v   = rv1 - rv0
      cands = ents.grep(Sketchup::Face).select do |fc|
        next false unless fc.valid?
        next false if fc.normal.dot(in_vec).abs < 0.98
        ax_mm, fu, fv = face_uv_center.call(fc)
        next false unless (ax_mm - fixed_coord).abs < 0.5
        fb = fc.bounds
        fu_span, fv_span = case axis
                           when :x then [(fb.max.y - fb.min.y).to_mm, (fb.max.z - fb.min.z).to_mm]
                           when :y then [(fb.max.x - fb.min.x).to_mm, (fb.max.z - fb.min.z).to_mm]
                           else         [(fb.max.x - fb.min.x).to_mm, (fb.max.y - fb.min.y).to_mm]
                           end
        fu_span <= (want_u + 4.0) && fv_span <= (want_v + 4.0) &&
          fu >= (ru0 - 0.8) && fu <= (ru1 + 0.8) &&
          fv >= (rv0 - 0.8) && fv <= (rv1 + 0.8)
      end
      cands.min_by do |fc|
        _ax, fu, fv = face_uv_center.call(fc)
        (fu - target_u)**2 + (fv - target_v)**2
      end
    end

    margin = 3.0
    bom_list = []

    holes.each do |h|
      shape = h["hinh"].to_s
      hx = h["x"].to_f
      hy = h["y"].to_f

      before_faces = ents.grep(Sketchup::Face).dup
      f_hole = nil

      if shape == "circle"
        dia = [[h["d"].to_f, 12.0].max, [u_len - 2.0 * margin, v_len - 2.0 * margin].min].min
        next if dia < 10.0
        r = dia / 2.0
        cu = [[u0 + hx, u0 + margin + r].max, u1 - margin - r].min
        cv = [[v0 + hy, v0 + margin + r].max, v1 - margin - r].min
        next if cu <= u0 + margin || cv <= v0 + margin
        edges = ents.add_circle(pt3.call(cu, cv), in_vec, r.mm, 24)
        f_hole = ents.grep(Sketchup::Face).find do |fc|
          fc.valid? && fc.loops.length == 1 && (fc.outer_loop.edges - edges).empty?
        end
        bom_list << { "hinh" => "tron", "x" => (cu - u0).round(1), "y" => (cv - v0).round(1), "d" => dia.round(1), "ten" => h["ten"].to_s } if f_hole
      elsif shape == "notch"
        goc = h["goc"].to_s
        goc = "tl" unless %w[bl br tl tr custom].include?(goc)
        hw = [[h["w"].to_f, 15.0].max, u_len].min
        hh = [[h["h"].to_f, 15.0].max, v_len].min
        hw = u_len if hw >= (u_len - 5.0)
        hh = v_len if hh >= (v_len - 5.0)
        if hw >= (u_len - 1.0) && hh >= (v_len - 1.0)
          hh = [v_len - 20.0, 15.0].max
        end
        case goc
        when "bl" then ru0 = u0;      ru1 = u0 + hw; rv0 = v0;      rv1 = v0 + hh
        when "br" then ru0 = u1 - hw; ru1 = u1;      rv0 = v0;      rv1 = v0 + hh
        when "tr" then ru0 = u1 - hw; ru1 = u1;      rv0 = v1 - hh; rv1 = v1
        when "custom"
          ru0 = [[u0 + hx, u0].max, u1 - hw].min
          rv0 = [[v0 + hy, v0].max, v1 - hh].min
          ru0 = u0 if (ru0 - u0).abs < 2.0
          ru0 = u1 - hw if ((u1 - hw) - ru0).abs < 2.0
          rv0 = v0 if (rv0 - v0).abs < 2.0
          rv0 = v1 - hh if ((v1 - hh) - rv0).abs < 2.0
          ru1 = ru0 + hw
          rv1 = rv0 + hh
        else           ru0 = u0;      ru1 = u0 + hw; rv0 = v1 - hh; rv1 = v1
        end
        next if ru1 <= ru0 + 5.0 || rv1 <= rv0 + 5.0
        pts = [pt3.call(ru0, rv0), pt3.call(ru1, rv0), pt3.call(ru1, rv1), pt3.call(ru0, rv1)]
        4.times { |i| ents.add_line(pts[i], pts[(i + 1) % 4]) rescue nil }
        f_hole = find_subface_in_box.call(ru0, ru1, rv0, rv1)
        f_hole ||= ents.grep(Sketchup::Face).find do |fc|
          next false unless fc.valid? && fc.normal.dot(in_vec).abs > 0.98
          _ax, fu, fv = face_uv_center.call(fc)
          fb = fc.bounds
          fu_span, fv_span = case axis
                             when :x then [(fb.max.y - fb.min.y).to_mm, (fb.max.z - fb.min.z).to_mm]
                             when :y then [(fb.max.x - fb.min.x).to_mm, (fb.max.z - fb.min.z).to_mm]
                             else         [(fb.max.x - fb.min.x).to_mm, (fb.max.y - fb.min.y).to_mm]
                             end
          fu_span <= (ru1 - ru0 + 6.0) && fv_span <= (rv1 - rv0 + 6.0) &&
            fu >= (ru0 - 2.0) && fu <= (ru1 + 2.0) && fv >= (rv0 - 2.0) && fv <= (rv1 + 2.0)
        end
        bom_list << { "hinh" => "khuyet_goc", "goc" => goc, "x" => (ru0 - u0).round(1), "y" => (rv0 - v0).round(1), "w" => hw.round(1), "h" => hh.round(1), "ten" => h["ten"].to_s } if f_hole
      else
        hw = [[h["w"].to_f, 12.0].max, u_len - 2.0 * margin].min
        hh = [[h["h"].to_f, 12.0].max, v_len - 2.0 * margin].min
        next if hw < 10.0 || hh < 10.0
        ru0 = [[u0 + hx, u0 + margin].max, u1 - margin - hw].min
        rv0 = [[v0 + hy, v0 + margin].max, v1 - margin - hh].min
        ru1 = ru0 + hw
        rv1 = rv0 + hh
        next if ru1 <= ru0 + 5.0 || rv1 <= rv0 + 5.0
        pts = [pt3.call(ru0, rv0), pt3.call(ru1, rv0), pt3.call(ru1, rv1), pt3.call(ru0, rv1)]
        e_rect = []
        4.times { |i| e_rect << ents.add_line(pts[i], pts[(i + 1) % 4]) }
        e_rect.compact!
        f_hole = ents.grep(Sketchup::Face).find do |fc|
          fc.valid? && fc.loops.length == 1 && (fc.outer_loop.edges - e_rect).empty?
        end
        f_hole ||= find_subface_in_box.call(ru0, ru1, rv0, rv1)
        bom_list << { "hinh" => "cn", "x" => (ru0 - u0).round(1), "y" => (rv0 - v0).round(1), "w" => hw.round(1), "h" => hh.round(1), "ten" => h["ten"].to_s } if f_hole
      end

      if f_hole && f_hole.valid?
        dir = (f_hole.normal.dot(in_vec) >= 0.0) ? 1.0 : -1.0
        f_hole.pushpull(dir * thickness_mm.mm) rescue nil
        if mat_wall
          (ents.grep(Sketchup::Face) - before_faces).each do |nf|
            next unless nf.valid?
            nf.material = mat_wall
            nf.back_material = mat_wall
          end
        end
      end
    end

    grp.set_attribute(DICT_BOM, "khoet_lo", JSON.generate(bom_list)) unless bom_list.empty?
  end


  # Tu dong phan tich cac vung khau cot / hop ky thuat / khau dam / khau go chan da hang muc
  # Ho tro nhieu cum khau DOC LAP dong thoi (theo sync_id) tren cung 1 khoang tu (cot + dam + go duoi + suot ngang)
  def infer_notch_regions(holes, m)
    return [] if holes.nil? || holes.empty?
    notches = holes.select { |h| h["hinh"].to_s == "notch" }
    return [] if notches.empty?

    rong     = m[:rong].to_f
    dv       = m[:day_van].to_f
    y0_t     = m[:y0_thung].to_f
    y_back   = m[:y_back_carc].to_f
    z_in0    = m[:z_in0].to_f
    z_in1    = m[:z_in1].to_f
    h_carc   = [z_in1 - z_in0, 50.0].max
    cao_chan = m[:cao_chan].to_f
    z_top    = m[:z_top].to_f

    day_x0 = m[:day_x0].to_f; day_x1 = m[:day_x1].to_f
    day_y0 = m[:day_y0].to_f; day_y1 = m[:day_y1].to_f
    noc_x0 = m[:noc_x0].to_f; noc_x1 = m[:noc_x1].to_f
    noc_y0 = m[:noc_y0].to_f; noc_y1 = m[:noc_y1].to_f
    hau_x0 = m[:hau_x0].to_f; hau_x1 = m[:hau_x1].to_f
    hau_z0 = m[:hau_z0].to_f; hau_z1 = m[:hau_z1].to_f
    hoi_y0 = m[:hoi_y0].to_f; hoi_y1 = m[:hoi_y1].to_f
    hoi_z0 = m[:hoi_z0].to_f; hoi_z1 = m[:hoi_z1].to_f

    clamp_w = lambda { |val, len| w = [[val.to_f, 15.0].max, len].min; (w >= len - 5.0) ? len : w }
    is_infill_on = lambda { |h| !(h.key?("infill") && h["infill"].to_i == 0) }

    # Giai toa do (u0..u1, v0..v1) cuc bo tren tung tam cho 1 notch bat ky (ca custom lan tl/tr/bl/br)
    notch_panel_uv = lambda do |h, u_min, u_max, v_min, v_max|
      u_len = [u_max - u_min, 15.0].max
      v_len = [v_max - v_min, 15.0].max
      w = clamp_w.call(h["w"], u_len)
      hh = clamp_w.call(h["h"], v_len)
      goc = h["goc"].to_s
      goc = "tl" unless %w[bl br tl tr custom].include?(goc)
      case goc
      when "bl" then [u_min, u_min + w, v_min, v_min + hh]
      when "br" then [u_max - w, u_max, v_min, v_min + hh]
      when "tr" then [u_max - w, u_max, v_max - hh, v_max]
      when "custom"
        ru0 = [[u_min + h["x"].to_f, u_min].max, u_max - w].min
        rv0 = [[v_min + h["y"].to_f, v_min].max, v_max - hh].min
        [ru0, ru0 + w, rv0, rv0 + hh]
      else           [u_min, u_min + w, v_max - hh, v_max]
      end
    end

    build_region_from_items = lambda do |gkey, items, corner_hint|
      x0s = []; x1s = []; y0s = []; y1s = []
      has_day = false; has_noc = false; top_hs = []; bot_hs = []
      has_hoi_l = false; has_hoi_r = false
      any_infill = false
      items.each do |h|
        any_infill = true if is_infill_on.call(h)
        vt = h["vt"].to_s
        if vt == "day"
          has_day = true
          rx0, rx1, ry0, ry1 = notch_panel_uv.call(h, day_x0, day_x1, day_y0, day_y1)
          x0s << rx0; x1s << rx1; y0s << ry0; y1s << ry1
        elsif vt == "noc"
          has_noc = true
          rx0, rx1, ry0, ry1 = notch_panel_uv.call(h, noc_x0, noc_x1, noc_y0, noc_y1)
          x0s << rx0; x1s << rx1; y0s << ry0; y1s << ry1
        elsif vt == "hau"
          rx0, rx1, rz0, rz1 = notch_panel_uv.call(h, hau_x0, hau_x1, hau_z0, hau_z1)
          x0s << rx0; x1s << rx1
          if rz1 >= hau_z1 - 6.0 && rz0 > hau_z0 + 15.0
            top_hs << (z_top - rz0)
          elsif rz0 <= hau_z0 + 6.0 && rz1 < hau_z1 - 15.0
            bot_hs << (rz1 - cao_chan)
          end
        elsif vt == "hoi_trai" || vt == "hoi_phai"
          ry0, ry1, rz0, rz1 = notch_panel_uv.call(h, hoi_y0, hoi_y1, hoi_z0, hoi_z1)
          y0s << ry0; y1s << ry1
          if vt == "hoi_trai"
            has_hoi_l = true
            x0s << 0.0; x1s << [dv + 10.0, 20.0].max
          else
            has_hoi_r = true
            x0s << [rong - dv - 10.0, rong - 20.0].min; x1s << rong
          end
          if rz1 >= hoi_z1 - 6.0 && rz0 > hoi_z0 + 15.0
            top_hs << (z_top - rz0)
          elsif rz0 <= hoi_z0 + 6.0 && rz1 < hoi_z1 - 15.0
            bot_hs << (rz1 - cao_chan)
          end
        end
      end

      return nil if x0s.empty? || y0s.empty?
      rx0 = x0s.min; rx1 = x1s.max
      ry0 = y0s.min; ry1 = y1s.max

      touch_l = (rx0 <= dv + 6.0)
      touch_r = (rx1 >= rong - dv - 6.0)
      side = if (touch_l && touch_r) || (has_hoi_l && has_hoi_r)
               :full
             elsif touch_l
               :left
             elsif touch_r
               :right
             else
               :mid
             end
      fb = (ry1 >= y_back - 8.0) ? :rear : ((ry0 <= y0_t + 8.0) ? :front : :rear)

      max_top_h = top_hs.max || 0.0
      max_bot_h = bot_hs.max || 0.0
      if has_day && !has_noc && (max_bot_h > 10.0 && max_bot_h < h_carc * 0.88)
        vpos = :bot;  cz0 = z_in0; cz1 = [cao_chan + max_bot_h, z_in1 - dv - 10.0].min
      elsif has_noc && !has_day && (max_top_h > 10.0 && max_top_h < h_carc * 0.88)
        vpos = :top;  cz0 = [z_top - max_top_h, z_in0 + dv + 10.0].max; cz1 = z_in1
      elsif !has_day && (max_top_h > 10.0 && max_top_h < h_carc * 0.88)
        vpos = :top;  cz0 = [z_top - max_top_h, z_in0 + dv + 10.0].max; cz1 = z_in1
      elsif !has_noc && (max_bot_h > 10.0 && max_bot_h < h_carc * 0.88)
        vpos = :bot;  cz0 = z_in0; cz1 = [cao_chan + max_bot_h, z_in1 - dv - 10.0].min
      else
        vpos = :full; cz0 = z_in0; cz1 = z_in1
      end

      rx0 = 0.0 if side == :left || side == :full
      rx1 = rong if side == :right || side == :full
      rx0 = [[rx0, dv + 10.0].max, rong - dv - 25.0].min if side == :right || side == :mid
      rx1 = [[rx1, rx0 + 15.0].max, rong - dv - 10.0].min if side == :left || side == :mid
      ry0 = [[ry0, y0_t + dv + 10.0].max, y_back - 10.0].min if fb == :rear
      ry1 = y_back if fb == :rear
      ry0 = y0_t if fb == :front
      ry1 = [[ry1, y0_t + 10.0].max, y_back - dv - 10.0].min if fb == :front

      {
        corner: corner_hint,
        side:   side,
        fb:     fb,
        vpos:   vpos,
        x0: rx0, x1: rx1,
        y0: ry0, y1: ry1,
        z0: cz0, z1: cz1,
        infill: any_infill,
        sync_key: gkey
      }
    end

    regions = []

    # 1. Cum dong bo theo sync_id (xu ly doc lap tung hang muc: cot, dam goc, dam suot, go duoi, khau giua...)
    synced_groups = {}
    unsynced = []
    notches.each do |h|
      sid = h["sync_id"].to_s.strip
      if !sid.empty?
        (synced_groups["sync_#{sid}"] ||= []) << h
      else
        unsynced << h
      end
    end

    synced_groups.each do |gkey, items|
      reg = build_region_from_items.call(gkey, items, :sync)
      regions << reg if reg
    end

    # 2. Cac notch custom khong co sync_id -> xu ly doc lap tung tam
    unsynced.select { |h| h["goc"].to_s == "custom" }.each_with_index do |h, idx|
      reg = build_region_from_items.call("_solo_#{idx}", [h], :custom)
      regions << reg if reg
    end

    # 3. Cac notch goc co dien khong co sync_id -> gom theo goc (tl/tr/bl/br)
    std_notches = unsynced.reject { |h| h["goc"].to_s == "custom" }
    [:tl, :tr, :bl, :br].each do |corner|
      is_left = (corner == :tl || corner == :bl)
      is_rear = (corner == :tl || corner == :tr)
      goc_hz  = corner.to_s

      matched_items = std_notches.select do |h|
        vt  = h["vt"].to_s
        goc = h["goc"].to_s
        goc = "tl" unless %w[bl br tl tr].include?(goc)
        if (vt == "day" || vt == "noc") && goc == goc_hz
          true
        elsif vt == "hau" && is_rear
          (is_left && (goc == "tl" || goc == "bl")) || (!is_left && (goc == "tr" || goc == "br"))
        elsif (vt == "hoi_trai" && is_left) || (vt == "hoi_phai" && !is_left)
          (is_rear && (goc == "tr" || goc == "br")) || (!is_rear && (goc == "tl" || goc == "bl"))
        else
          false
        end
      end
      next if matched_items.empty?
      reg = build_region_from_items.call("_corner_#{corner}", matched_items, corner)
      next unless reg
      if reg[:side] == :full
        next if regions.any? { |r| r[:side] == :full && r[:fb] == reg[:fb] && r[:vpos] == reg[:vpos] }
      end
      regions << reg
    end

    regions
  end

  def build_notch_infill_panels(ents, tags, mats, holes, m)
    regions = infer_notch_regions(holes, m)
    return [] if regions.empty?

    tag_thung   = tags["01_Thung_Tu"]
    mat_thung   = mats[:thung]
    rong        = m[:rong].to_f
    dv          = m[:day_van].to_f
    y0_t        = m[:y0_thung].to_f
    y_back      = m[:y_back_carc].to_f
    y_rear_stop = m[:has_hau] ? [m[:y_hau_in].to_f, y_back].min : y_back
    z_in0       = m[:z_in0].to_f
    z_in1       = m[:z_in1].to_f

    regions.each_with_index do |r, idx|
      next if r.key?(:infill) && !r[:infill]
      sfx = "#{r[:corner].to_s.upcase}_#{idx + 1}"
      if r[:fb] == :rear
        y_in = r[:y0] - dv
        next if y_in < y0_t + 2.0
        y_len_doc = y_rear_stop - y_in
        next if y_len_doc < 5.0

        if r[:vpos] == :full
          hz_in = z_in1 - z_in0
          next if hz_in < 10.0
          if r[:side] == :left
            add_box(ents, "Hoi_Khau_Doc_#{sfx}",   tag_thung, mat_thung, r[:x1],      y_in, z_in0, dv,                y_len_doc, hz_in)
            add_box(ents, "Hau_Khau_Ngang_#{sfx}", tag_thung, mat_thung, dv,          y_in, z_in0, [r[:x1] - dv, 0.0].max, dv,   hz_in)
          elsif r[:side] == :right
            add_box(ents, "Hoi_Khau_Doc_#{sfx}",   tag_thung, mat_thung, r[:x0] - dv, y_in, z_in0, dv,                y_len_doc, hz_in)
            add_box(ents, "Hau_Khau_Ngang_#{sfx}", tag_thung, mat_thung, r[:x0],      y_in, z_in0, [(rong - dv) - r[:x0], 0.0].max, dv, hz_in)
          elsif r[:side] == :mid
            add_box(ents, "Hoi_Khau_Trai_#{sfx}",  tag_thung, mat_thung, r[:x0] - dv, y_in, z_in0, dv,                y_len_doc, hz_in)
            add_box(ents, "Hoi_Khau_Phai_#{sfx}",  tag_thung, mat_thung, r[:x1],      y_in, z_in0, dv,                y_len_doc, hz_in)
            add_box(ents, "Hau_Khau_Ngang_#{sfx}", tag_thung, mat_thung, r[:x0],      y_in, z_in0, [r[:x1] - r[:x0], 0.0].max, dv, hz_in)
          else
            add_box(ents, "Hau_Khau_Ngang_#{sfx}", tag_thung, mat_thung, dv,          y_in, z_in0, [rong - 2.0 * dv, 0.0].max, dv, hz_in)
          end
        elsif r[:vpos] == :top
          zc = r[:z0]
          hz_drop = z_in1 - zc
          hz_side = z_in1 - (zc - dv)
          next if hz_drop < 5.0 || (zc - dv) < z_in0
          if r[:side] == :left
            wx = [r[:x1] - dv, 0.0].max
            add_box(ents, "Noc_Khau_Dam_#{sfx}", tag_thung, mat_thung, dv,      y_in, zc - dv, wx, y_len_doc, dv)
            add_box(ents, "Hau_Khau_Dam_#{sfx}", tag_thung, mat_thung, dv,      y_in, zc,      wx, dv,        hz_drop)
            add_box(ents, "Hoi_Khau_Dam_#{sfx}", tag_thung, mat_thung, r[:x1],  y_in, zc - dv, dv, y_len_doc, hz_side)
          elsif r[:side] == :right
            wx = [(rong - dv) - r[:x0], 0.0].max
            add_box(ents, "Noc_Khau_Dam_#{sfx}", tag_thung, mat_thung, r[:x0],      y_in, zc - dv, wx, y_len_doc, dv)
            add_box(ents, "Hau_Khau_Dam_#{sfx}", tag_thung, mat_thung, r[:x0],      y_in, zc,      wx, dv,        hz_drop)
            add_box(ents, "Hoi_Khau_Dam_#{sfx}", tag_thung, mat_thung, r[:x0] - dv, y_in, zc - dv, dv, y_len_doc, hz_side)
          elsif r[:side] == :mid
            wx = [r[:x1] - r[:x0], 0.0].max
            add_box(ents, "Noc_Khau_Dam_#{sfx}",      tag_thung, mat_thung, r[:x0],      y_in, zc - dv, wx, y_len_doc, dv)
            add_box(ents, "Hau_Khau_Dam_#{sfx}",      tag_thung, mat_thung, r[:x0],      y_in, zc,      wx, dv,        hz_drop)
            add_box(ents, "Hoi_Khau_Trai_Dam_#{sfx}", tag_thung, mat_thung, r[:x0] - dv, y_in, zc - dv, dv, y_len_doc, hz_side)
            add_box(ents, "Hoi_Khau_Phai_Dam_#{sfx}", tag_thung, mat_thung, r[:x1],      y_in, zc - dv, dv, y_len_doc, hz_side)
          else
            wx = [rong - 2.0 * dv, 0.0].max
            add_box(ents, "Noc_Khau_Dam_#{sfx}", tag_thung, mat_thung, dv, y_in, zc - dv, wx, y_len_doc, dv)
            add_box(ents, "Hau_Khau_Dam_#{sfx}", tag_thung, mat_thung, dv, y_in, zc,      wx, dv,        hz_drop)
          end
        else
          zc = r[:z1]
          hz_rise = zc - z_in0
          hz_side = (zc + dv) - z_in0
          next if hz_rise < 5.0 || (zc + dv) > z_in1
          if r[:side] == :left
            wx = [r[:x1] - dv, 0.0].max
            add_box(ents, "Day_Khau_Duoi_#{sfx}", tag_thung, mat_thung, dv,     y_in, zc,    wx, y_len_doc, dv)
            add_box(ents, "Hau_Khau_Duoi_#{sfx}", tag_thung, mat_thung, dv,     y_in, z_in0, wx, dv,        hz_rise)
            add_box(ents, "Hoi_Khau_Duoi_#{sfx}", tag_thung, mat_thung, r[:x1], y_in, z_in0, dv, y_len_doc, hz_side)
          elsif r[:side] == :right
            wx = [(rong - dv) - r[:x0], 0.0].max
            add_box(ents, "Day_Khau_Duoi_#{sfx}", tag_thung, mat_thung, r[:x0],      y_in, zc,    wx, y_len_doc, dv)
            add_box(ents, "Hau_Khau_Duoi_#{sfx}", tag_thung, mat_thung, r[:x0],      y_in, z_in0, wx, dv,        hz_rise)
            add_box(ents, "Hoi_Khau_Duoi_#{sfx}", tag_thung, mat_thung, r[:x0] - dv, y_in, z_in0, dv, y_len_doc, hz_side)
          elsif r[:side] == :mid
            wx = [r[:x1] - r[:x0], 0.0].max
            add_box(ents, "Day_Khau_Duoi_#{sfx}",      tag_thung, mat_thung, r[:x0],      y_in, zc,    wx, y_len_doc, dv)
            add_box(ents, "Hau_Khau_Duoi_#{sfx}",      tag_thung, mat_thung, r[:x0],      y_in, z_in0, wx, dv,        hz_rise)
            add_box(ents, "Hoi_Khau_Trai_Duoi_#{sfx}", tag_thung, mat_thung, r[:x0] - dv, y_in, z_in0, dv, y_len_doc, hz_side)
            add_box(ents, "Hoi_Khau_Phai_Duoi_#{sfx}", tag_thung, mat_thung, r[:x1],      y_in, z_in0, dv, y_len_doc, hz_side)
          else
            wx = [rong - 2.0 * dv, 0.0].max
            add_box(ents, "Day_Khau_Duoi_#{sfx}", tag_thung, mat_thung, dv, y_in, zc,    wx, y_len_doc, dv)
            add_box(ents, "Hau_Khau_Duoi_#{sfx}", tag_thung, mat_thung, dv, y_in, z_in0, wx, dv,        hz_rise)
          end
        end
      else
        y_out = r[:y1] + dv
        next if y_out > y_rear_stop - 2.0
        y_len_doc = y_out - y0_t
        hz_in = z_in1 - z_in0
        next if y_len_doc < 5.0 || hz_in < 10.0
        if r[:side] == :left
          add_box(ents, "Hoi_Khau_Doc_#{sfx}",   tag_thung, mat_thung, r[:x1],      y0_t,   z_in0, dv,                y_len_doc, hz_in)
          add_box(ents, "Hau_Khau_Ngang_#{sfx}", tag_thung, mat_thung, dv,          r[:y1], z_in0, [r[:x1] - dv, 0.0].max, dv,   hz_in)
        elsif r[:side] == :right
          add_box(ents, "Hoi_Khau_Doc_#{sfx}",   tag_thung, mat_thung, r[:x0] - dv, y0_t,   z_in0, dv,                y_len_doc, hz_in)
          add_box(ents, "Hau_Khau_Ngang_#{sfx}", tag_thung, mat_thung, r[:x0],      r[:y1], z_in0, [(rong - dv) - r[:x0], 0.0].max, dv, hz_in)
        elsif r[:side] == :mid
          add_box(ents, "Hoi_Khau_Trai_#{sfx}",  tag_thung, mat_thung, r[:x0] - dv, y0_t,   z_in0, dv,                y_len_doc, hz_in)
          add_box(ents, "Hoi_Khau_Phai_#{sfx}",  tag_thung, mat_thung, r[:x1],      y0_t,   z_in0, dv,                y_len_doc, hz_in)
          add_box(ents, "Hau_Khau_Ngang_#{sfx}", tag_thung, mat_thung, r[:x0],      r[:y1], z_in0, [r[:x1] - r[:x0], 0.0].max, dv, hz_in)
        end
      end
    end

    regions
  end

  def carve_shelf_for_notches(g_dot, z_dot, dv, u0, u1, v0, v1, regions)
    return if g_dot.nil? || !g_dot.valid? || regions.nil? || regions.empty?
    syn = []
    regions.each do |r|
      next if (z_dot + dv) <= (r[:z0] - dv + 0.5) || z_dot >= (r[:z1] + dv - 0.5)
      pad = (r.key?(:infill) && !r[:infill]) ? 0.0 : dv
      if r[:fb] == :rear
        d_cut = v1 - (r[:y0] - pad)
        next if d_cut <= 5.0
        if r[:side] == :full
          syn << { "hinh" => "notch", "goc" => "tl", "w" => (u1 - u0), "h" => d_cut, "ten" => "Ne_Khau_Suot" }
        elsif r[:side] == :left
          w_cut = (r[:x1] + pad) - u0
          syn << { "hinh" => "notch", "goc" => "tl", "w" => w_cut, "h" => d_cut, "ten" => "Ne_Khau" } if w_cut > 5.0
        elsif r[:side] == :right
          w_cut = u1 - (r[:x0] - pad)
          syn << { "hinh" => "notch", "goc" => "tr", "w" => w_cut, "h" => d_cut, "ten" => "Ne_Khau" } if w_cut > 5.0
        elsif r[:side] == :mid
          rx0 = [r[:x0] - pad, u0].max; rx1 = [r[:x1] + pad, u1].min
          ry0 = [r[:y0] - pad, v0].max
          syn << { "hinh" => "notch", "goc" => "custom", "x" => (rx0 - u0), "y" => (ry0 - v0), "w" => (rx1 - rx0), "h" => (v1 - ry0), "ten" => "Ne_Khau_Giua" } if (rx1 - rx0) > 5.0
        end
      else
        d_cut = (r[:y1] + pad) - v0
        next if d_cut <= 5.0
        if r[:side] == :full
          syn << { "hinh" => "notch", "goc" => "bl", "w" => (u1 - u0), "h" => d_cut, "ten" => "Ne_Khau_Suot" }
        elsif r[:side] == :left
          w_cut = (r[:x1] + pad) - u0
          syn << { "hinh" => "notch", "goc" => "bl", "w" => w_cut, "h" => d_cut, "ten" => "Ne_Khau" } if w_cut > 5.0
        elsif r[:side] == :right
          w_cut = u1 - (r[:x0] - pad)
          syn << { "hinh" => "notch", "goc" => "br", "w" => w_cut, "h" => d_cut, "ten" => "Ne_Khau" } if w_cut > 5.0
        elsif r[:side] == :mid
          rx0 = [r[:x0] - pad, u0].max; rx1 = [r[:x1] + pad, u1].min
          ry1 = [r[:y1] + pad, v1].min
          syn << { "hinh" => "notch", "goc" => "custom", "x" => (rx0 - u0), "y" => 0.0, "w" => (rx1 - rx0), "h" => (ry1 - v0), "ten" => "Ne_Khau_Giua" } if (rx1 - rx0) > 5.0
        end
      end
    end
    carve_panel_cutouts(g_dot, :z, z_dot, dv, u0, u1, v0, v1, syn, nil) unless syn.empty?
  end

  def trim_rear_rail_x(x0, x1, z_lo, z_hi, dv, regions)
    return [x0, x1] if regions.nil? || regions.empty?
    rx0 = x0; rx1 = x1
    regions.each do |r|
      next unless r[:fb] == :rear
      next if z_hi <= (r[:z0] - dv + 0.5) || z_lo >= (r[:z1] + dv - 0.5)
      pad = (r.key?(:infill) && !r[:infill]) ? 0.0 : dv
      if r[:side] == :full
        return [0.0, 0.0]
      elsif r[:side] == :left
        rx0 = [rx0, r[:x1] + pad].max
      elsif r[:side] == :right
        rx1 = [rx1, r[:x0] - pad].min
      end
    end
    [rx0, rx1]
  end

  def trim_rear_rail_segments(x0, x1, z_lo, z_hi, dv, regions)
    return [[x0, x1]] if regions.nil? || regions.empty?
    segs = [[x0, x1]]
    regions.each do |r|
      next unless r[:fb] == :rear
      next if z_hi <= (r[:z0] - dv + 0.5) || z_lo >= (r[:z1] + dv - 0.5)
      pad = (r.key?(:infill) && !r[:infill]) ? 0.0 : dv
      cx0 = (r[:side] == :full) ? -1e6 : ((r[:side] == :left) ? -1e6 : (r[:x0] - pad))
      cx1 = (r[:side] == :full) ?  1e6 : ((r[:side] == :right) ? 1e6 : (r[:x1] + pad))
      nxt = []
      segs.each do |sa, sb|
        if cx1 <= sa + 0.5 || cx0 >= sb - 0.5
          nxt << [sa, sb]
        else
          nxt << [sa, cx0] if (cx0 - sa) > 12.0
          nxt << [cx1, sb] if (sb - cx1) > 12.0
        end
      end
      segs = nxt
    end
    segs
  end

  # Loc / dich chuyen chan nhua khi Day_Tu bi khau goc / khau cot / khau go chan -> tranh chan lo lung ngoai khong khi!
  def filter_legs_for_notches(legs, cao_chan, y_min_safe, regions)
    return legs if legs.nil? || legs.empty? || regions.nil? || regions.empty?
    bot_regs = regions.select { |r| r[:vpos] == :full || r[:vpos] == :bot || r[:z0].to_f <= (cao_chan + 30.0) }
    return legs if bot_regs.empty?

    collides = lambda do |lx, ly|
      cx = lx + 43.0; cy = ly + 26.0
      bot_regs.any? do |r|
        pad = 4.0
        (lx + 80.0 > r[:x0] - pad) && (lx + 6.0 < r[:x1] + pad) &&
          (ly + 48.0 > r[:y0] - pad) && (ly + 4.0 < r[:y1] + pad) &&
          (cx >= r[:x0] - 25.0 && cx <= r[:x1] + 25.0 && cy >= r[:y0] - 20.0 && cy <= r[:y1] + 20.0)
      end
    end

    out = []
    legs.each do |ln, lx, ly, lr|
      unless collides.call(lx, ly)
        out << [ln, lx, ly, lr]
        next
      end
      # Thu lui chan ve phia truoc (tranh khau phia sau) neu con du khoang an toan
      hit_r = bot_regs.find { |r| (lx + 80.0 > r[:x0] - 4.0) && (lx + 6.0 < r[:x1] + 4.0) && (ly + 48.0 > r[:y0] - 4.0) && (ly + 4.0 < r[:y1] + 4.0) }
      if hit_r && hit_r[:fb] == :rear
        ly_try = hit_r[:y0] - 62.0
        if ly_try >= y_min_safe && !collides.call(lx, ly_try)
          out << [ln, lx, ly_try, lr]
          next
        end
      end
      # Khong co vi tri hop le tren Day_Tu -> bo chan tranh lo lung!
    end
    out
  end

  # ---------------- 4c. CO CAU TAY NANG BLUM AVENTOS / CANH LAT 3D & HOP NGAN KEO 5 CHI TIET ----------------
  def add_top_hinge_plate(parent_ents, name, tag, mat, x, y, z_under)
    grp = parent_ents.add_group
    grp.name  = name
    grp.layer = tag
    ents = grp.entities
    # De ban le ngang bat mat duoi Noc/Dot (2 vit cach nhau 32mm theo truc X, cach mep truoc 37mm)
    add_box(ents, "Than_De_Tren", tag, mat, x - 24.0, y - 8.0, z_under - 4.0, 48.0, 16.0, 4.0)
    [-16.0, 16.0].each do |dx|
      fh = ents.add_face(ents.add_circle([(x + dx).mm, y.mm, (z_under - 0.2).mm], [0, 0, 1], 2.5.mm, 12))
      if fh
        fh.reverse! if fh.normal.z < 0
        fh.pushpull(10.2.mm)
      end
    end
    paint_ents(ents, mat)
    grp
  end

  def carve_top_hinge_cups_on_door(door_grp, is_go, is_ck53, d_back, w, h, tags, mats, bl_mep = 95.0, cfg = nil)
    return unless door_grp && door_grp.valid? && w >= 180.0 && h >= 120.0
    hspec  = resolve_hinge_brand_spec(cfg)
    kc_min = is_go ? 60.0 : (is_ck53 ? 85.0 : 65.0)
    kc_eff = [[bl_mep.to_f, kc_min].max, w * 0.35].min
    xs = if w >= 900.0
           [kc_eff, w * 0.5, w - kc_eff]
         else
           [kc_eff, w - kc_eff]
         end
    z_cup = h - hspec[:cup_k]
    z_vit = h - (hspec[:cup_k] + hspec[:screw_offset])
    r_cup = (is_go || is_ck53) ? hspec[:cup_r] : 7.5
    cup_d = (is_go || is_ck53) ? [hspec[:cup_depth], d_back - 3.0].min : 10.0

    # Tim group tam go chinh de duc chen CNC that tren mat sau canh
    target_ents = nil
    if is_go
      pan_grp = door_grp.entities.grep(Sketchup::Group).find do |g|
        g.name.start_with?("Tam_Go", "Tam_Nen")
      end
      target_ents = pan_grp ? pan_grp.entities : door_grp.entities
    end

    xs.each_with_index do |hx, idx|
      carved = false
      if target_ents
        before_n = target_ents.grep(Sketchup::Face).length
        carve_circle_on_back(target_ents, hx, d_back, z_cup, r_cup, cup_d, 20, mats[:cup_cnc])
        if r_cup > 10.0
          carve_circle_on_back(target_ents, hx - hspec[:screw_half], d_back, z_vit, 2.2, [10.0, cup_d].min, 10, mats[:cup_cnc])
          carve_circle_on_back(target_ents, hx + hspec[:screw_half], d_back, z_vit, 2.2, [10.0, cup_d].min, 10, mats[:cup_cnc])
        end
        carved = (target_ents.grep(Sketchup::Face).length > before_n)
      end
      unless carved
        # Hien thi chen CNC 3D cho canh kinh / canh 3D (quay dong bo theo canh)
        cg = door_grp.entities.add_group
        cg.name  = "Chen_BL_Lat_#{idx + 1}"
        cg.layer = tags["06_Ban_Le_CNC"]
        fc = cg.entities.add_face(cg.entities.add_circle([hx.mm, (d_back - 0.5).mm, z_cup.mm], [0, -1, 0], r_cup.mm, 18))
        if fc
          fc.reverse! if fc.normal.y > 0
          fc.pushpull(cup_d.mm)
          paint_ents(cg.entities, mats[:cup_cnc])
        end
      end
    end
    xs
  end

  def add_drawer_box_3d(parent_ents, name, tag, mat_box, mat_rail, x_in, y_front, z_bot, w_in, d_box, h_box, thk = 18.0)
    return nil if w_in < 80.0 || d_box < 80.0 || h_box < 45.0
    grp = parent_ents.add_group
    grp.name  = name
    grp.layer = tag
    ents = grp.entities
    dv = [thk.to_f, 12.0].max
    w_mid = [w_in - 2.0 * dv, 20.0].max
    # 2 thanh hoi ngan keo + truoc + sau + day 9mm
    add_box(ents, "Thanh_Trai",  tag, mat_box, x_in,            y_front,            z_bot, dv,    d_box, h_box)
    add_box(ents, "Thanh_Phai",  tag, mat_box, x_in + w_in - dv, y_front,           z_bot, dv,    d_box, h_box)
    add_box(ents, "Thanh_Truoc", tag, mat_box, x_in + dv,       y_front,            z_bot, w_mid, dv,    h_box)
    add_box(ents, "Thanh_Sau",   tag, mat_box, x_in + dv,       y_front + d_box - dv, z_bot, w_mid, dv,  h_box)
    add_box(ents, "Day_NK_9mm",  tag, mat_box, x_in + dv,       y_front + dv,       z_bot + 10.0, w_mid, [d_box - 2.0 * dv, 20.0].max, 9.0)
    # 2 thanh ray truot bi / am 2 ben
    rail_h = [h_box * 0.36, 42.0].min
    rail_z = z_bot + 12.0
    add_box(ents, "Ray_Truot_T", tag, mat_rail, x_in - 12.0,     y_front + 4.0, rail_z, 11.5, [d_box - 8.0, 60.0].max, rail_h)
    add_box(ents, "Ray_Truot_P", tag, mat_rail, x_in + w_in + 0.5, y_front + 4.0, rail_z, 11.5, [d_box - 8.0, 60.0].max, rail_h)
    grp
  end

  def add_blum_lift_hardware(ents, tags, mats, prefix, y0_thung, z_top_zone, rong, day_van, h_zone, z_zone, tn_type, mo_cua_pct, goc_lat_deg, is_bifold)
    # V50.1: Bo hinh ve 3D hop/tay don tay nang Blum & Piston — CHI DINH VI LO KHOAN CNC O5mm TREN 2 HOI TU!
    tag_cnc = tags["06_Ban_Le_CNC"]
    mat_cnc = mats[:cup_cnc]
    z_in_top = z_top_zone - day_van
    z_min_ok = z_zone + 20.0

    # Tinh toa do (Y, Z) cac lo khoan CNC chuan 32mm tren 2 tam hoi
    holes_yz = if tn_type == 6
                 # Piston thuy luc: 2 lo bat de hoi O5x10mm (cach nhau 32mm)
                 p_z0 = [z_in_top - [h_zone * 0.45, 165.0].min, z_min_ok + 20.0].max
                 p_y0 = y0_thung + [h_zone * 0.34, 105.0].min
                 [[p_y0, p_z0], [p_y0, [p_z0 - 32.0, z_min_ok].max]]
               else
                 # Blum Aventos HF / HK / HL / HS / HK-S: 3-4 lo dinh vi O5x12mm chuan 37mm / +32mm / +128mm
                 z1 = [z_in_top - 38.5, z_min_ok + 36.0].max
                 z2 = [z1 - 32.0, z_min_ok].max
                 y_front = y0_thung + 37.0
                 y_back  = y0_thung + (tn_type == 5 ? 133.0 : 165.0)
                 pts = [[y_front, z1], [y_front, z2], [y_back, z1]]
                 pts << [y_front, z1 - 192.0] if (z1 - 192.0) >= z_min_ok
                 pts
               end

    grp_tag = (tn_type == 6) ? "Lo_CNC_Piston" : "Lo_CNC_Blum"
    depth_mm = (tn_type == 6) ? 10.2 : 12.2

    [[day_van, -1, "Trai"], [rong - day_van, 1, "Phai"]].each do |x_face, dir_x, side_lbl|
      grp = ents.add_group
      grp.name  = "#{prefix}_#{grp_tag}_#{side_lbl}"
      grp.layer = tag_cnc
      ge = grp.entities
      x_s = x_face + (dir_x > 0 ? -0.2 : 0.2)
      holes_yz.each do |hy, hz|
        fh = ge.add_face(ge.add_circle([x_s.mm, hy.mm, hz.mm], [dir_x, 0, 0], 2.5.mm, 8))
        if fh
          fh.reverse! if (fh.normal.x * dir_x) < 0
          fh.pushpull(depth_mm.mm)
        end
      end
      paint_ents(ge, mat_cnc) if mat_cnc
    end
  end

  def add_blum_lift_doors(ents, prefix, tags, mats, y_canh, y0_thung, z_zone, z_top_zone, rong, day_van, h_zone, w_don, khe_trai, khe_phai, khe_giua, d_canh_go, is_go, is_kinh, wood_style, p_w, hien_bl, cfg_door, tn_type, mo_cua_pct, goc_lat_deg, ty_le_hf, is_bifold, is_piston2 = false, sauthung = 330.0, ket_cau = 4, notch_regs = [])
    return if h_zone < 80.0 || w_don < 80.0 || (!is_go && !is_kinh)
    lift_frac = [[mo_cua_pct.to_f / 100.0, 0.0].max, 1.0].min
    eff_tn    = is_bifold ? 1 : (is_piston2 ? 6 : [[tn_type.to_i, 2].max, 6].min)
    goc_d     = [[goc_lat_deg.to_f, 45.0].max, 110.0].min
    lift_ang  = lift_frac * goc_d
    is_ck53_d = (cfg_door["n01_loai_canh"].to_i == 4)
    d_back_d  = is_go ? d_canh_go : (is_ck53_d ? 18.0 : 20.0)
    bl_mep_d  = cfg_door["n09_bl_mep"].to_f

    cfg_lift = cfg_door.dup
    cfg_lift["n03_chieu_tay"] = 2 if cfg_lift["n03_chieu_tay"].to_i == 0

    if is_piston2
      # CANH LAT MO DOI — PISTON 2 TANG DOC LAP (CO DOT NGAN GIUA)
      tl    = [[ty_le_hf.to_f, 30.0].max, 70.0].min
      h_bot = [(h_zone - khe_giua) * (tl / 100.0), 100.0].max
      h_top = [h_zone - khe_giua - h_bot, 100.0].max
      z_div = z_zone + h_bot + khe_giua * 0.5 - day_van * 0.5
      dot_ly = [sauthung - 10.0 - day_van - (ket_cau == 3 ? 15.0 : 0.0), 80.0].max
      g_div = add_box(ents, "Dot_Ngan_Lat_2Tang", tags["01_Thung_Tu"], mats[:thung], day_van, y0_thung + 10.0, z_div, rong - 2.0 * day_van, dot_ly, day_van)
      carve_shelf_for_notches(g_div, z_div, day_van, day_van, rong - day_van, y0_thung + 10.0, y0_thung + 10.0 + dot_ly, notch_regs) unless notch_regs.empty?

      [
        ["#{prefix}_LatDoi_Duoi", z_zone, h_bot, z_div + day_van, z_div],
        ["#{prefix}_LatDoi_Tren", z_zone + h_bot + khe_giua, h_top, z_top_zone, z_top_zone - day_van]
      ].each_with_index do |(dname, zd0, hd, z_top_sub, z_plate_under), tidx|
        add_blum_lift_hardware(ents, tags, mats, "#{prefix}_T#{tidx + 1}", y0_thung, z_top_sub, rong, day_van, hd, zd0, 6, mo_cua_pct, goc_d, false)
        gd = if is_go
               add_wood_door(ents, dname, tags, mats, :drawer, wood_style, 0.0, 0.0, 0.0, w_don, hd, d_canh_go, 0.0, false, [], cfg_lift)
             else
               add_glass_door(ents, dname, tags, mats, :drawer, p_w, 0.0, 0.0, 0.0, w_don, hd, 0.0, cfg_lift, [])
             end
        if gd
          if hien_bl
            xs_c = carve_top_hinge_cups_on_door(gd, is_go, is_ck53_d, d_back_d, w_don, hd, tags, mats, bl_mep_d, cfg_door)
            (xs_c || []).each_with_index do |hx_rel, hi|
              add_top_hinge_plate(ents, "De_BL_Lat_T#{tidx + 1}_#{hi + 1}", tags["06_Ban_Le_CNC"], mats[:cup_cnc], khe_trai + hx_rel, y0_thung + 37.0, z_plate_under)
            end
          end
          tr_d = Geom::Transformation.translation([khe_trai.mm, y_canh.mm, (zd0 + hd).mm]) *
                 Geom::Transformation.rotation([0, 0, 0], [1, 0, 0], -lift_ang.degrees) *
                 Geom::Transformation.translation([0, 0, (-hd).mm])
          gd.transformation = tr_d * gd.transformation
        end
      end
      return
    end

    add_blum_lift_hardware(ents, tags, mats, prefix, y0_thung, z_top_zone, rong, day_van, h_zone, z_zone, eff_tn, mo_cua_pct, goc_d, is_bifold)

    if is_bifold
      tl    = [[ty_le_hf.to_f, 30.0].max, 70.0].min
      h_bot = [(h_zone - khe_giua) * (tl / 100.0), 80.0].max
      h_top = [h_zone - khe_giua - h_bot, 80.0].max
      cfg_top_hf = cfg_lift.merge("n02_tay_nam" => 5, "w07_tay_go" => "standard", "n18_tay_ck20" => 0)
      g_top = if is_go
                add_wood_door(ents, "#{prefix}_BlumHF_Tren", tags, mats, :drawer, wood_style, 0.0, 0.0, 0.0, w_don, h_top, d_canh_go, 0.0, false, [], cfg_top_hf)
              else
                add_glass_door(ents, "#{prefix}_BlumHF_Tren", tags, mats, :drawer, p_w, 0.0, 0.0, 0.0, w_don, h_top, 0.0, cfg_top_hf, [])
              end
      g_bot = if is_go
                add_wood_door(ents, "#{prefix}_BlumHF_Duoi", tags, mats, :drawer, wood_style, 0.0, 0.0, 0.0, w_don, h_bot, d_canh_go, 0.0, false, [], cfg_lift)
              else
                add_glass_door(ents, "#{prefix}_BlumHF_Duoi", tags, mats, :drawer, p_w, 0.0, 0.0, 0.0, w_don, h_bot, 0.0, cfg_lift, [])
              end
      z_hinge_top = z_zone + h_zone
      a1 = lift_frac * (goc_d * 0.72)
      if g_top
        if hien_bl
          xs_c = carve_top_hinge_cups_on_door(g_top, is_go, is_ck53_d, d_back_d, w_don, h_top, tags, mats, bl_mep_d, cfg_door)
          (xs_c || []).each_with_index do |hx_rel, hi|
            add_top_hinge_plate(ents, "#{prefix}_De_BL_Tren_HF_#{hi + 1}", tags["06_Ban_Le_CNC"], mats[:cup_cnc], khe_trai + hx_rel, y0_thung + 37.0, z_top_zone - day_van)
          end
        end
        tr_t = Geom::Transformation.translation([khe_trai.mm, y_canh.mm, z_hinge_top.mm]) *
               Geom::Transformation.rotation([0, 0, 0], [1, 0, 0], -a1.degrees) *
               Geom::Transformation.translation([0, 0, (-h_top).mm])
        g_top.transformation = tr_t * g_top.transformation
      end
      dy_j = -h_top * Math.sin(a1.degrees)
      dz_j = -h_top * Math.cos(a1.degrees) - khe_giua
      if g_bot
        a_bot = (lift_frac > 0.01) ? (lift_frac * 10.0) : 0.0
        tr_b = Geom::Transformation.translation([khe_trai.mm, (y_canh + dy_j).mm, (z_hinge_top + dz_j).mm]) *
               Geom::Transformation.rotation([0, 0, 0], [1, 0, 0], a_bot.degrees) *
               Geom::Transformation.translation([0, 0, (-h_bot).mm])
        g_bot.transformation = tr_b * g_bot.transformation
      end
      if hien_bl
        dz_h = -h_top * Math.cos(a1.degrees) - khe_giua * 0.5
        [khe_trai + 70.0, rong - khe_phai - 70.0].each_with_index do |hx_m, hi|
          add_box(ents, "#{prefix}_Ban_Le_Giua_HF_#{hi + 1}", tags["06_Ban_Le_CNC"], mats[:pk_inox], hx_m - 12.0, y_canh + dy_j + d_canh_go * 0.4, z_hinge_top + dz_h - 10.0, 24.0, 12.0, 20.0)
        end
      end
    else
      g_fl = if is_go
               add_wood_door(ents, "#{prefix}_Lat_Blum", tags, mats, :drawer, wood_style, 0.0, 0.0, 0.0, w_don, h_zone, d_canh_go, 0.0, false, [], cfg_lift)
             else
               add_glass_door(ents, "#{prefix}_Lat_Blum", tags, mats, :drawer, p_w, 0.0, 0.0, 0.0, w_don, h_zone, 0.0, cfg_lift, [])
             end
      if g_fl
        if hien_bl && (eff_tn == 2 || eff_tn == 5 || eff_tn == 6)
          xs_c = carve_top_hinge_cups_on_door(g_fl, is_go, is_ck53_d, d_back_d, w_don, h_zone, tags, mats, bl_mep_d, cfg_door)
          (xs_c || []).each_with_index do |hx_rel, hi|
            add_top_hinge_plate(ents, "#{prefix}_De_BL_Lat_#{hi + 1}", tags["06_Ban_Le_CNC"], mats[:cup_cnc], khe_trai + hx_rel, y0_thung + 37.0, z_top_zone - day_van)
          end
        end
        if eff_tn == 3
          dy_hl = -240.0 * lift_frac
          dz_hl = (h_zone * 0.85) * lift_frac
          tr_f = Geom::Transformation.translation([khe_trai.mm, (y_canh + dy_hl).mm, (z_zone + dz_hl).mm])
        elsif eff_tn == 4
          a_hs = lift_frac * 95.0
          dy_hs = -160.0 * Math.sin(lift_frac * Math::PI * 0.65)
          dz_hs = (h_zone * 0.55) * lift_frac
          tr_f = Geom::Transformation.translation([khe_trai.mm, (y_canh + dy_hs).mm, (z_zone + h_zone + dz_hs).mm]) *
                 Geom::Transformation.rotation([0, 0, 0], [1, 0, 0], -a_hs.degrees) *
                 Geom::Transformation.translation([0, 0, (-h_zone).mm])
        else
          tr_f = Geom::Transformation.translation([khe_trai.mm, y_canh.mm, (z_zone + h_zone).mm]) *
                 Geom::Transformation.rotation([0, 0, 0], [1, 0, 0], -lift_ang.degrees) *
                 Geom::Transformation.translation([0, 0, (-h_zone).mm])
        end
        g_fl.transformation = tr_f * g_fl.transformation
      end
    end
  end


  def add_poly_slab_z(parent_ents, name, tag, mat, pts_xy, z0, dz)
    return nil if pts_xy.size < 3 || dz <= 0.1
    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag
    f = grp.entities.add_face(pts_xy.map { |px, py| [px.mm, py.mm, z0.mm] })
    if f
      f.reverse! if f.normal.z < 0
      f.pushpull(dz.mm)
      paint_ents(grp.entities, mat)
    end
    grp
  end

  # ---------------- 4c. MO PHONG THIET BI 3D (PHU HOI + CHI TIET BOSCH S8) & GIA RUOU ----------------
  def add_cyl_y(parent_ents, name, tag, mat, cx, y0, cz, r_mm, depth_mm, segs = 24)
    return nil if r_mm <= 0.5 || depth_mm.abs <= 0.2
    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag
    f = grp.entities.add_face(grp.entities.add_circle([cx.mm, y0.mm, cz.mm], [0, -1, 0], r_mm.mm, segs))
    if f
      f.reverse! if f.normal.y > 0
      f.pushpull(depth_mm.mm)
      paint_ents(grp.entities, mat)
    end
    grp
  end

  def add_appliance_mockup(parent_ents, name, tag, mats, body_x, body_y, z, body_w, body_d, h_body, kind = :oven, face_x = nil, face_y = nil, face_w = nil, face_d = 20.0, h_face = nil)
    return nil if body_w < 120.0 || h_body < 120.0 || body_d < 80.0
    fx = face_x.nil? ? body_x : face_x.to_f
    fy = face_y.nil? ? (body_y - face_d) : face_y.to_f
    fw = face_w.nil? ? body_w : face_w.to_f
    fd = [face_d.to_f, 16.0].max
    fh = h_face.nil? ? h_body : h_face.to_f
    return nil if fw < 120.0 || fh < 120.0

    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag
    ents = grp.entities

    mat_glass   = mats[:tb_kinh]
    mat_win     = mats[:tb_kinh_mo] || mats[:tb_kinh]
    mat_cav     = mats[:tb_khoang]  || mats[:pk_nhom]
    mat_tft     = mats[:tb_tft]     || mats[:tb_inox]
    mat_inox    = mats[:tb_inox]
    mat_body    = mats[:pk_nhom]
    mat_wire    = mats[:pk_inox]

    # Than may lot long giua 2 tam hoi (x = body_x .. body_x + body_w, y = body_y .. body_y + body_d)
    add_box(ents, "Than_May", tag, mat_body, body_x, body_y, z + 2.0, body_w, body_d, [h_body - 4.0, 80.0].max)

    if kind == :fridge
      # Tu lanh Side-by-Side 2 canh + ngan lay nuoc/da + luoi tan nhiet chan
      add_box(ents, "Chan_Tan_Nhiet", tag, mat_body, fx + 4.0, fy + 2.0, z, fw - 8.0, 16.0, 28.0)
      dw = (fw - 8.0) * 0.5 - 2.0
      dh = [fh - 34.0, 200.0].max
      add_box(ents, "Canh_TL_Trai", tag, mat_glass, fx + 2.0, fy, z + 32.0, dw, fd, dh)
      add_box(ents, "Canh_TL_Phai", tag, mat_glass, fx + 2.0 + dw + 6.0, fy, z + 32.0, dw, fd, dh)
      add_box(ents, "Nep_Giua_TL",  tag, mat_inox,  fx + fw * 0.5 - 2.0, fy + 2.0, z + 32.0, 4.0, 10.0, dh)
      # Tay nam dung 2 ben
      hy0 = z + fh * 0.30
      hh  = [fh * 0.34, 420.0].min
      add_box(ents, "Tay_TL_T", tag, mat_inox, fx + dw - 20.0, fy - 24.0, hy0, 12.0, 12.0, hh)
      add_box(ents, "Tay_TL_P", tag, mat_inox, fx + dw + 16.0, fy - 24.0, hy0, 12.0, 12.0, hh)
      [hy0 + 20.0, hy0 + hh - 28.0].each_with_index do |cz, idx|
        add_box(ents, "Chan_TL_T#{idx+1}", tag, mat_inox, fx + dw - 18.0, fy - 12.0, cz, 8.0, 12.0, 8.0)
        add_box(ents, "Chan_TL_P#{idx+1}", tag, mat_inox, fx + dw + 18.0, fy - 12.0, cz, 8.0, 12.0, 8.0)
      end
      # Hoc lay nuoc / da tren canh trai
      disp_w = [dw * 0.48, 175.0].min
      disp_h = 260.0
      disp_x = fx + 2.0 + (dw - disp_w) * 0.5
      disp_z = z + fh * 0.48
      add_box(ents, "Hoc_Lay_Nuoc", tag, mat_cav, disp_x, fy - 1.5, disp_z, disp_w, 4.0, disp_h)
      add_box(ents, "Man_Hinh_TL",  tag, mat_tft, disp_x + 12.0, fy - 2.5, disp_z + disp_h - 46.0, disp_w - 24.0, 2.0, 28.0)
      add_box(ents, "Khay_Nuoc_TL", tag, mat_inox, disp_x + 6.0, fy - 3.5, disp_z + 2.0, disp_w - 12.0, 5.0, 10.0)
      return grp
    end

    if kind == :dishwasher
      # May rua bat am tu: than ben trong + bang dieu khien an mep tren
      add_box(ents, "Bang_DK_MRB", tag, mat_inox, body_x + 6.0, body_y - 12.0, z + h_body - 42.0, body_w - 12.0, 12.0, 36.0)
      return grp
    end

    # === LO NUONG (:oven) & LO VI SONG (:microwave) -- MAT KINH PHU KIN 2 HOI (fx..fx+fw, y = fy) ===
    ctrl_h = (kind == :microwave) ? [fh * 0.24, 78.0].max : [fh * 0.175, 100.0].max
    ctrl_h = [ctrl_h, fh - 120.0].min
    vent_h = 8.0
    z_ctrl0 = z + fh - ctrl_h
    z_door0 = z + 4.0
    z_door1 = z_ctrl0 - vent_h - 2.0

    # 1. Nep inox tren & duoi + thanh phan cach bang dieu khien
    add_box(ents, "Nep_Inox_Tren", tag, mat_inox, fx, fy + 2.0, z + fh - 5.0, fw, fd - 2.0, 5.0)
    add_box(ents, "Nep_Inox_Duoi", tag, mat_inox, fx, fy + 2.0, z, fw, fd - 2.0, 5.0)
    add_box(ents, "Khe_Tan_Nhiet", tag, mat_cav,  fx + 8.0, fy + 1.0, z_door1 + 1.0, fw - 16.0, fd - 1.0, vent_h)
    # 2. Bang dieu khien tren (phu hoi) + man hinh TFT + vong xoay inox Bosch S8 + phim cam ung
    add_box(ents, "Mat_Bang_DK", tag, mat_glass, fx, fy, z_ctrl0, fw, fd, ctrl_h - 5.0)
    ctrl_mid_z = z_ctrl0 + (ctrl_h - 5.0) * 0.50
    tft_w = [fw * 0.23, 125.0].min
    tft_h = [ctrl_h * 0.38, 34.0].min
    add_box(ents, "Man_Hinh_TFT", tag, mat_tft, fx + fw * 0.5 - tft_w * 0.5, fy - 1.0, ctrl_mid_z - tft_h * 0.5, tft_w, 2.0, tft_h)
    # Vong xoay trung tam (hoac lech phai cho lo vi song)
    dial_x = (kind == :microwave) ? (fx + fw - 72.0) : (fx + fw * 0.5 + tft_w * 0.5 + 34.0)
    dial_x = [dial_x, fx + fw - 38.0].min
    add_cyl_y(ents, "Vong_Xoay_Inox", tag, mat_inox,  dial_x, fy, ctrl_mid_z, [ctrl_h * 0.26, 22.0].min, 4.0, 24)
    add_cyl_y(ents, "Num_Xoay_Den",   tag, mat_glass, dial_x, fy - 1.2, ctrl_mid_z, [ctrl_h * 0.19, 16.0].min, 4.5, 24)
    # Day phim cam ung ben trai
    4.times do |i|
      dot_x = fx + 44.0 + i * 26.0
      next if dot_x > fx + fw * 0.5 - tft_w * 0.5 - 18.0
      add_cyl_y(ents, "Phim_CU_#{i+1}", tag, mat_inox, dot_x, fy, ctrl_mid_z, 3.2, 1.5, 12)
    end
    # 3. Vien khung cua kinh phu kin 2 hoi (4 canh quanh o kinh trong suot!)
    door_h = [z_door1 - z_door0, 80.0].max
    st_lr  = (kind == :microwave) ? 58.0 : 54.0
    st_tb  = (kind == :microwave) ? 38.0 : 48.0
    win_w  = [fw - 2.0 * st_lr, 100.0].max
    win_h  = [door_h - 2.0 * st_tb, 60.0].max
    win_x  = fx + (fw - win_w) * 0.5
    win_z  = z_door0 + (door_h - win_h) * 0.5
    # 4 thanh vien kinh den quanh o kinh nhin thau
    add_box(ents, "Vien_Cua_Trai", tag, mat_glass, fx, fy, z_door0, st_lr, fd, door_h)
    add_box(ents, "Vien_Cua_Phai", tag, mat_glass, fx + fw - st_lr, fy, z_door0, st_lr, fd, door_h)
    add_box(ents, "Vien_Cua_Duoi", tag, mat_glass, fx + st_lr, fy, z_door0, fw - 2.0 * st_lr, fd, st_tb)
    add_box(ents, "Vien_Cua_Tren", tag, mat_glass, fx + st_lr, fy, win_z + win_h, fw - 2.0 * st_lr, fd, [z_door1 - (win_z + win_h), 12.0].max)
    # O kinh cua lo ban trong suot
    add_box(ents, "O_Kinh_Cua_Lo", tag, mat_win, win_x, fy + 2.0, win_z, win_w, 6.0, win_h)
    # Chi inox vien canh doc
    add_box(ents, "Nep_Cua_Trai", tag, mat_inox, fx, fy + 1.0, z_door0, 3.0, fd - 1.0, door_h)
    add_box(ents, "Nep_Cua_Phai", tag, mat_inox, fx + fw - 3.0, fy + 1.0, z_door0, 3.0, fd - 1.0, door_h)

    # 4. Khoang lo ben trong (nhin xuyen qua o kinh!)
    cav_d = [body_d - 40.0, 120.0].min
    add_box(ents, "Khoang_Day", tag, mat_cav, body_x + 28.0, fy + 18.0, z_door0 + 20.0, [body_w - 56.0, 80.0].max, cav_d, 10.0)
    add_box(ents, "Khoang_Sau", tag, mat_cav, body_x + 28.0, fy + 18.0 + cav_d - 10.0, z_door0 + 20.0, [body_w - 56.0, 80.0].max, 10.0, [door_h - 40.0, 60.0].max)
    if kind == :oven
      2.times do |ri|
        rz = z_door0 + 48.0 + ri * ((door_h - 90.0) * 0.48)
        rx0 = body_x + 36.0; rw = [body_w - 72.0, 80.0].max
        add_box(ents, "Vi_Nuong_#{ri+1}", tag, mat_wire, rx0, fy + 26.0, rz, rw, cav_d - 24.0, 3.0)
      end
      # Tay cam ngang Bosch S8
      bar_z = z_door1 - 24.0
      if bar_z > z_door0 + 50.0
        add_box(ents, "Tay_Cam_TB", tag, mat_inox, fx + 48.0, fy - 28.0, bar_z, [fw - 96.0, 120.0].max, 11.0, 12.0)
        add_cyl_y(ents, "Chan_Tay_T", tag, mat_inox, fx + 62.0, fy, bar_z + 6.0, 5.5, 22.0, 14)
        add_cyl_y(ents, "Chan_Tay_P", tag, mat_inox, fx + fw - 62.0, fy, bar_z + 6.0, 5.5, 22.0, 14)
      end
    else
      # Dia xoay kinh tron trong lo vi song
      disc_g = ents.add_group; disc_g.name = "Dia_Thuy_Tinh_VS"; disc_g.layer = tag
      fd_c = disc_g.entities.add_face(disc_g.entities.add_circle([(fx + fw * 0.5).mm, (fy + 22.0 + cav_d * 0.45).mm, (z_door0 + 34.0).mm], [0, 0, 1], [win_w * 0.34, 120.0].min.mm, 24))
      if fd_c; fd_c.reverse! if fd_c.normal.z < 0; fd_c.pushpull(6.0.mm); paint_ents(disc_g.entities, mat_wire); end
      # Tay mo ngan / tay cam gon
      bar_z = z_door1 - 20.0
      if bar_z > z_door0 + 40.0
        add_box(ents, "Tay_Cam_VS", tag, mat_inox, fx + 52.0, fy - 24.0, bar_z, [fw - 104.0, 100.0].max, 9.0, 10.0)
        add_cyl_y(ents, "Chan_VS_T", tag, mat_inox, fx + 66.0, fy, bar_z + 5.0, 4.5, 19.0, 12)
        add_cyl_y(ents, "Chan_VS_P", tag, mat_inox, fx + fw - 66.0, fy, bar_z + 5.0, 4.5, 19.0, 12)
      end
    end
    grp
  end

  def add_wine_x_rack(parent_ents, name, tag, mat, x0, y0, z0, w, d, h, day_van = 18.0)
    return nil if w < 140.0 || h < 140.0 || d < 80.0
    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag
    ents = grp.entities

    t = [day_van * 0.85, 15.0].min
    cols = [(w / 240.0).round, 2].max
    cols = 1 if w < 340.0
    cw = (w - (cols - 1) * t) / cols.to_f

    (1...cols).each do |i|
      vx = x0 + i * cw + (i - 1) * t
      add_box(ents, "Vach_O_Ruou_#{i}", tag, mat, vx, y0, z0, t, d, h)
    end

    cols.times do |i|
      bx0 = x0 + i * (cw + t)
      bx1 = bx0 + cw
      bz0 = z0
      bz1 = z0 + h
      diag_len = Math.hypot(cw, h)
      next if diag_len < 60.0
      nx = -h / diag_len * (t * 0.45)
      nz =  cw / diag_len * (t * 0.45)
      l1 = [
        [(bx0 - nx).mm, y0.mm, (bz0 - nz).mm],
        [(bx0 + nx).mm, y0.mm, (bz0 + nz).mm],
        [(bx1 + nx).mm, y0.mm, (bz1 + nz).mm],
        [(bx1 - nx).mm, y0.mm, (bz1 - nz).mm]
      ]
      l2 = l1.map { |px, _py, pz| [px, (y0 + d).mm, pz] }
      g1 = ents.add_group; g1.name = "Cheo_X1_#{i+1}"; g1.layer = tag
      loft_loops(g1.entities, l1, l2, mat, false, false)

      nx2 = h / diag_len * (t * 0.45)
      nz2 = cw / diag_len * (t * 0.45)
      l3 = [
        [(bx0 - nx2).mm, y0.mm, (bz1 - nz2).mm],
        [(bx0 + nx2).mm, y0.mm, (bz1 + nz2).mm],
        [(bx1 + nx2).mm, y0.mm, (bz0 + nz2).mm],
        [(bx1 - nx2).mm, y0.mm, (bz0 - nz2).mm]
      ]
      l4 = l3.map { |px, _py, pz| [px, (y0 + d).mm, pz] }
      g2 = ents.add_group; g2.name = "Cheo_X2_#{i+1}"; g2.layer = tag
      loft_loops(g2.entities, l3, l4, mat, false, false)
    end
    grp
  end

  def add_wine_glass_rails(parent_ents, tag, mat, x0, y0, z_top_under, w, d)
    return if w < 160.0 || d < 180.0
    n_rails = [(w / 115.0).floor, 2].max
    step = w / (n_rails + 1.0)
    grp = parent_ents.add_group
    grp.name = "Gia_Treo_Ly"
    grp.layer = tag
    n_rails.times do |i|
      rx = x0 + step * (i + 1)
      add_box(grp.entities, "Thanh_Ly_#{i+1}", tag, mat, rx - 14.0, y0 + 20.0, z_top_under - 32.0, 28.0, [d - 50.0, 120.0].max, 4.0)
      add_box(grp.entities, "Tru_Ly_T_#{i+1}", tag, mat, rx - 14.0, y0 + 20.0, z_top_under - 28.0, 4.0,  [d - 50.0, 120.0].max, 28.0)
      add_box(grp.entities, "Tru_Ly_P_#{i+1}", tag, mat, rx + 10.0, y0 + 20.0, z_top_under - 28.0, 4.0,  [d - 50.0, 120.0].max, 28.0)
    end
    grp
  end

  # Tao ban sao cfg doc lap cho tung canh tren/duoi (chinh loai tay nam & chieu tay rieng biet)
  def build_zone_door_cfg(cfg, tay_ovr, chieu_ovr, default_chieu, is_go, is_kinh, wood_style)
    zcfg = cfg.dup
    zwood = wood_style
    loai_c = cfg["n01_loai_canh"].to_i
    is_ck53 = (loai_c == 4)
    is_go_cn = (loai_c == 1 || loai_c == 2)
    zcfg["n03_chieu_tay"] = (chieu_ovr.to_i > 0) ? chieu_ovr.to_i : default_chieu

    case tay_ovr.to_i
    when 1 # Nhan mo (khong tay)
      zcfg["n02_tay_nam"]  = 5
      zcfg["n18_tay_ck20"] = 0
      zcfg["w07_tay_go"]   = "standard" if is_go_cn
      zwood = :flat if is_go && !is_go_cn && wood_style == :bevel
    when 2 # Vat canh 45
      zcfg["n02_tay_nam"]  = 2
      zcfg["n18_tay_ck20"] = 2
      zcfg["w07_tay_go"]   = "bevel_k" if is_go_cn
      zwood = :bevel if is_go && !is_go_cn
    when 3 # Tay am C
      zcfg["n02_tay_nam"]  = 3 if is_ck53
      zcfg["w07_tay_go"]   = "alu_c" if is_go_cn
    when 4 # Tay am J
      zcfg["n02_tay_nam"]  = 4 if is_ck53
      zcfg["w07_tay_go"]   = "alu_j" if is_go_cn
    when 5 # Tay duong CNC 53 / Tay vuong 20
      zcfg["n02_tay_nam"]  = 6 if is_ck53
      zcfg["n18_tay_ck20"] = 1 if is_kinh && !is_ck53
      zcfg["w07_tay_go"]   = "j_direct" if is_go_cn
    when 6 # Tay am lien canh J (go CN)
      zcfg["w07_tay_go"]   = "j_direct" if is_go_cn
      zcfg["n02_tay_nam"]  = 4 if is_ck53
    end
    [zcfg, zwood]
  end

  # Helper dung canh don/doi/ngan keo/lat len doc lap cho bat ky khoang [px..px+w_zone, pz..pz+h_zone]
  def add_zone_doors(ents, prefix, tags, mats, px, y_canh, y0_thung, pz, w_zone, h_zone, d_canh_go, is_go, is_kinh, wood_style, p_w, ang_deg, hien_bl, bl_mep, cfg, day_van, force_double = nil, door_mode = nil, pull_mm = 0.0)
    return if w_zone < 80.0 || h_zone < 80.0
    khe_trai = cfg["p02_khe_trai"].to_f
    khe_phai = cfg["p03_khe_phai"].to_f
    khe_giua = cfg["p05_khe_giua"].to_f

    mode = door_mode || (force_double.nil? ? ((w_zone >= 650.0) ? :double : :left) : (force_double ? :double : :left))
    return if mode == :open

    bl_cnt = (h_zone < 900.0) ? 2 : (h_zone < 1500.0 ? 3 : 4)
    kc_eff = [bl_mep, is_kinh ? (p_w + 30.0) : 50.0].max
    hzs = []
    if h_zone > 2.0 * kc_eff + 20.0
      bl_cnt.times { |i| hzs << (kc_eff + i * ((h_zone - 2.0 * kc_eff) / (bl_cnt - 1.0))) }
    else
      hzs << (h_zone / 2.0)
    end

    case mode
    when :double
      wd = [(w_zone - khe_trai - khe_phai - khe_giua) / 2.0, 50.0].max
      if is_go
        add_wood_door(ents, "#{prefix}_Trai", tags, mats, :left,  wood_style, px + khe_trai,          y_canh, pz, wd, h_zone, d_canh_go, ang_deg, hien_bl, hzs, cfg)
        add_wood_door(ents, "#{prefix}_Phai", tags, mats, :right, wood_style, px + w_zone - khe_phai, y_canh, pz, wd, h_zone, d_canh_go, ang_deg, hien_bl, hzs, cfg)
      elsif is_kinh
        add_glass_door(ents, "#{prefix}_Trai", tags, mats, :left,  p_w, px + khe_trai,          y_canh, pz, wd, h_zone, ang_deg, cfg, hzs)
        add_glass_door(ents, "#{prefix}_Phai", tags, mats, :right, p_w, px + w_zone - khe_phai, y_canh, pz, wd, h_zone, ang_deg, cfg, hzs)
      end
      if hien_bl && (is_go || is_kinh)
        hzs.each_with_index do |zh, i|
          add_hinge_plate(ents, "De_#{prefix}_T#{i+1}", tags["06_Ban_Le_CNC"], mats[:cup_cnc], px + day_van, y0_thung + 37.0, pz + zh, -1)
          add_hinge_plate(ents, "De_#{prefix}_P#{i+1}", tags["06_Ban_Le_CNC"], mats[:cup_cnc], px + w_zone - day_van, y0_thung + 37.0, pz + zh, 1)
        end
      end
    when :right
      wd = [w_zone - khe_trai - khe_phai, 50.0].max
      if is_go
        add_wood_door(ents, "#{prefix}_Phai", tags, mats, :right, wood_style, px + w_zone - khe_phai, y_canh, pz, wd, h_zone, d_canh_go, ang_deg, hien_bl, hzs, cfg)
      elsif is_kinh
        add_glass_door(ents, "#{prefix}_Phai", tags, mats, :right, p_w, px + w_zone - khe_phai, y_canh, pz, wd, h_zone, ang_deg, cfg, hzs)
      end
      if hien_bl && (is_go || is_kinh)
        hzs.each_with_index { |zh, i| add_hinge_plate(ents, "De_#{prefix}_P#{i+1}", tags["06_Ban_Le_CNC"], mats[:cup_cnc], px + w_zone - day_van, y0_thung + 37.0, pz + zh, 1) }
      end
    when :drawer
      wd = [w_zone - khe_trai - khe_phai, 50.0].max
      if is_go
        add_wood_door(ents, "#{prefix}_NK", tags, mats, :drawer, wood_style, px + khe_trai, y_canh - pull_mm, pz, wd, h_zone, d_canh_go, 0.0, false, [], cfg)
      elsif is_kinh
        add_glass_door(ents, "#{prefix}_NK", tags, mats, :drawer, p_w, px + khe_trai, y_canh - pull_mm, pz, wd, h_zone, 0.0, cfg, [])
      end
    when :flip_up
      wd = [w_zone - khe_trai - khe_phai, 50.0].max
      dg = if is_go
             add_wood_door(ents, "#{prefix}_LatLen", tags, mats, :drawer, wood_style, 0.0, 0.0, 0.0, wd, h_zone, d_canh_go, 0.0, false, [], cfg)
           elsif is_kinh
             add_glass_door(ents, "#{prefix}_LatLen", tags, mats, :drawer, p_w, 0.0, 0.0, 0.0, wd, h_zone, 0.0, cfg, [])
           end
      if dg
        tr_flip = Geom::Transformation.translation([(px + khe_trai).mm, y_canh.mm, (pz + h_zone).mm]) *
                  Geom::Transformation.rotation([0, 0, 0], [1, 0, 0], -ang_deg.degrees) *
                  Geom::Transformation.translation([0, 0, (-h_zone).mm])
        dg.transformation = tr_flip * dg.transformation
      end
    else # :left
      wd = [w_zone - khe_trai - khe_phai, 50.0].max
      if is_go
        add_wood_door(ents, "#{prefix}_Trai", tags, mats, :left, wood_style, px + khe_trai, y_canh, pz, wd, h_zone, d_canh_go, ang_deg, hien_bl, hzs, cfg)
      elsif is_kinh
        add_glass_door(ents, "#{prefix}_Trai", tags, mats, :left, p_w, px + khe_trai, y_canh, pz, wd, h_zone, ang_deg, cfg, hzs)
      end
      if hien_bl && (is_go || is_kinh)
        hzs.each_with_index { |zh, i| add_hinge_plate(ents, "De_#{prefix}_T#{i+1}", tags["06_Ban_Le_CNC"], mats[:cup_cnc], px + day_van, y0_thung + 37.0, pz + zh, -1) }
      end
    end
  end

  # ---------------- 4d. HE TU GOC DUOI & TU GOC TREO (GOC L VUONG / VAT 45 / GOC MU) ----------------
  # ---------------- 4d-0. PHU KIEN & KET CAU TU GOC MU (XA BAT CANH KHAU NGAM / LIEN HOAN / CHIEC LA) ----------------
  # Thanh xa dung bat canh (sau 74mm, day day_van): Tu duoi khau ngam chu L tranh Xa_Truoc_Goc 74mm; Tu treo thang dung toi Noc
  def add_blind_corner_stile(parent_ents, name, tag, mat, x0, day_van, y0, xa_d, z0, z1, is_wall, front_rail_h = 74.0, notch_d = nil)
    return nil if (z1 - z0) <= 20.0 || xa_d <= day_van + 5.0
    nd = notch_d.nil? ? day_van.to_f : notch_d.to_f
    nh = front_rail_h.to_f
    if is_wall || nd <= 0.5 || nh <= 0.5
      return add_box(parent_ents, name, tag, mat, x0, y0, z0, day_van, xa_d, z1 - z0)
    end
    z_notch = [z1 - nh, z0 + 20.0].max
    if nd >= (xa_d - 5.0)
      return add_box(parent_ents, name, tag, mat, x0, y0, z0, day_van, xa_d, z_notch - z0)
    end
    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag
    ents = grp.entities
    pts = [
      [x0.mm, y0.mm,         z0.mm],
      [x0.mm, (y0 + xa_d).mm, z0.mm],
      [x0.mm, (y0 + xa_d).mm, z1.mm],
      [x0.mm, (y0 + nd).mm,   z1.mm],
      [x0.mm, (y0 + nd).mm,   z_notch.mm],
      [x0.mm, y0.mm,          z_notch.mm]
    ]
    f = ents.add_face(pts)
    if f
      f.reverse! if f.normal.x < 0
      f.pushpull(day_van.mm)
      paint_ents(ents, mat)
    end
    grp
  end

  # Hoi mat truoc nam theo truc X (cho Tu Goc L) co khau goc tren ben phai (:right) hoac ben trai (:left)
  def add_front_side_panel_y(parent_ents, name, tag, mat, x0, x1, y0, day_van, z0, z1, notch_side, kt_h, kt_d)
    lx = x1 - x0
    return nil if lx <= 5.0 || (z1 - z0) <= 5.0
    if kt_h <= 0.5 || kt_d <= 0.5 || kt_d >= (lx - 8.0)
      return add_box(parent_ents, name, tag, mat, x0, y0, z0, lx, day_van, z1 - z0)
    end
    zk = [z1 - kt_h, z0 + 5.0].max
    pts = if notch_side == :right
            [
              [x0.mm, y0.mm, z0.mm], [x1.mm, y0.mm, z0.mm], [x1.mm, y0.mm, zk.mm],
              [(x1 - kt_d).mm, y0.mm, zk.mm], [(x1 - kt_d).mm, y0.mm, z1.mm], [x0.mm, y0.mm, z1.mm]
            ]
          else
            [
              [x0.mm, y0.mm, z0.mm], [x1.mm, y0.mm, z0.mm], [x1.mm, y0.mm, z1.mm],
              [(x0 + kt_d).mm, y0.mm, z1.mm], [(x0 + kt_d).mm, y0.mm, zk.mm], [x0.mm, y0.mm, zk.mm]
            ]
          end
    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag
    f = grp.entities.add_face(pts)
    if f
      f.reverse! if f.normal.y < 0
      f.pushpull(day_van.mm)
      paint_ents(grp.entities, mat)
    end
    grp
  end

  # Thanh xa dung bat ban le vuong goc 90 do voi canh cheo (cho Tu Goc Kim Cuong 45 do)
  # Ve thanh 1 khoi ran sach (co san vet khau goc tren kt_h x kt_d neu lap canh go vat 45 do)
  def add_oriented_stile(parent_ents, name, tag, mat, px, py, ux, uy, nx, ny, day_van, depth, z0, z1, kt_h = 0.0, kt_d = 0.0)
    return nil if depth <= 5.0 || (z1 - z0) <= 5.0 || day_van <= 1.0
    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag
    ents = grp.entities

    has_n = (kt_h > 0.5 && kt_d > 0.5 && kt_d < (depth - 5.0))
    pts_tz = if has_n
               zk = [z1 - kt_h, z0 + 5.0].max
               [[0.0, z0], [depth, z0], [depth, z1], [kt_d, z1], [kt_d, zk], [0.0, zk]]
             else
               [[0.0, z0], [depth, z0], [depth, z1], [0.0, z1]]
             end
    pts3d = pts_tz.map { |t, z| [(px + t * nx).mm, (py + t * ny).mm, z.mm] }
    f = ents.add_face(pts3d)
    if f
      u_vec = Geom::Vector3d.new(ux, uy, 0.0)
      f.reverse! if f.normal.dot(u_vec) < 0
      f.pushpull(day_van.mm)
      paint_ents(ents, mat)
    end
    grp
  end

  # Tam da giac dung (cho Hoi / Xa dung goc vat 45 do) co khau giat mat truoc o dinh (cao kt_h)
  def add_notched_poly_slab_z(parent_ents, name, tag, mat, poly_lo, poly_hi, z0, z1, kt_h)
    return nil if poly_lo.size < 3 || (z1 - z0) <= 0.5
    if kt_h <= 0.5 || poly_hi.nil? || poly_hi.size < 3
      return add_poly_slab_z(parent_ents, name, tag, mat, poly_lo, z0, z1 - z0)
    end
    zk = [z1 - kt_h, z0 + 5.0].max
    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag
    f1 = grp.entities.add_face(poly_lo.map { |px, py| [px.mm, py.mm, z0.mm] })
    if f1
      f1.reverse! if f1.normal.z < 0
      f1.pushpull((zk - z0).mm)
    end
    if (z1 - zk) > 0.5
      f2 = grp.entities.add_face(poly_hi.map { |px, py| [px.mm, py.mm, zk.mm] })
      if f2
        f2.reverse! if f2.normal.z < 0
        f2.pushpull((z1 - zk).mm)
      end
    end
    paint_ents(grp.entities, mat)
    grp
  end

  # Bo Gia Goc Lien Hoan 4 ro 3D (2 ro truoc gan sau canh keo ra + 2 ro sau truot ngang ve cua khoang)
  def add_magic_corner_3d(parent_ents, tag, mats, huong, day_van, rong, y0_thung, sauthung, z0, z_top, x_open0, x_open1, x_blind0, x_blind1, mo_cua, pk_dong)
    open_w  = x_open1 - x_open0
    blind_w = x_blind1 - x_blind0
    h_in    = z_top - z0 - 80.0
    return if open_w < 180.0 || blind_w < 160.0 || h_in < 260.0

    mat_pk = (pk_dong == 2) ? mats[:pk_nhom] : mats[:pk_inox]
    grp = parent_ents.add_group
    grp.name = "PK_Gia_Goc_Lien_Hoan_4Ro"
    grp.layer = tag
    ents = grp.entities

    ratio   = [[mo_cua.to_f / 100.0, 0.0].max, 1.0].min
    pull_y  = [[sauthung - 110.0, 390.0].min, 150.0].max * ratio
    slide_x = [blind_w - 40.0, open_w].min * ratio
    dir_x   = (huong == 1) ? 1.0 : -1.0  # huong 1: blind ben trai -> truot sang phai (+X)

    # Khung ray day co dinh tren Day_Tu
    add_box(ents, "Ray_Day_Goc", tag, mats[:pk_nhom], day_van + 15.0, y0_thung + 35.0, z0 + 2.0, rong - 2.0 * day_van - 30.0, sauthung - 75.0, 14.0)

    # Kich thuoc 2 ro truoc (gan canh) & 2 ro sau (truot ngang)
    wf = [[open_w - 46.0, 360.0].min, 160.0].max
    df = [[sauthung - 130.0, 400.0].min, 240.0].max
    wb = [[blind_w - 60.0, 380.0].min, 160.0].max
    db = [[sauthung - 130.0, 420.0].min, 240.0].max
    hb = [[h_in * 0.24, 115.0].min, 70.0].max

    zf1 = z0 + 38.0
    zf2 = z0 + [h_in * 0.54, hb + 130.0].max
    xf  = x_open0 + (open_w - wf) / 2.0
    yf  = y0_thung + 22.0 - pull_y

    # 2 ro truoc + 2 thanh dung gan mat sau canh
    add_basket(ents, "Ro_Truoc_Duoi", tag, mat_pk, xf, yf, zf1, wf, df, hb)
    add_basket(ents, "Ro_Truoc_Tren", tag, mat_pk, xf, yf, zf2, wf, df, hb)
    add_box(ents, "Khung_Gan_Canh_1", tag, mats[:pk_nhom], xf + 15.0, yf - 16.0, zf1, 14.0, 16.0, (zf2 + hb) - zf1)
    add_box(ents, "Khung_Gan_Canh_2", tag, mats[:pk_nhom], xf + wf - 29.0, yf - 16.0, zf1, 14.0, 16.0, (zf2 + hb) - zf1)

    # 2 ro sau (truot ngang ve phia cua khi keo mo)
    xb = x_blind0 + (blind_w - wb) / 2.0 + dir_x * slide_x
    yb = y0_thung + [sauthung - db - 35.0, 65.0].max
    add_basket(ents, "Ro_Sau_Duoi", tag, mat_pk, xb, yb, zf1, wb, db, hb)
    add_basket(ents, "Ro_Sau_Tren", tag, mat_pk, xb, yb, zf2, wb, db, hb)
    grp
  end

  # Bo Gia Chiec La / Mam Xoay Goc 2 Tang 3D (Truc dung + 2 khay cong xoay qua cua khoang)
  def add_lemans_corner_3d(parent_ents, tag, mats, huong, day_van, rong, y0_thung, sauthung, z0, z_top, x_pole, mo_cua, pk_dong)
    h_in = z_top - z0 - 40.0
    return if h_in < 260.0 || sauthung < 260.0

    mat_tray = (pk_dong == 2) ? mats[:pk_nhom] : mats[:pk_inox]
    grp = parent_ents.add_group
    grp.name = "PK_Gia_Chiec_La_2Tang"
    grp.layer = tag
    ents = grp.entities

    y_pole = y0_thung + [sauthung * 0.42, 190.0].min
    # Truc xoay Inox dung
    gp = ents.add_group; gp.name = "Truc_Xoay_Goc"; gp.layer = tag
    fp = gp.entities.add_face(gp.entities.add_circle([x_pole.mm, y_pole.mm, z0.mm], [0, 0, 1], 14.0.mm, 18))
    if fp
      fp.reverse! if fp.normal.z < 0
      fp.pushpull((h_in - 15.0).mm)
      paint_ents(gp.entities, mats[:pk_inox])
    end

    # Ban kinh khay chiec la phu hop khoang mu
    rx = [[(huong == 1 ? (x_pole - day_van) : (rong - day_van - x_pole)) * 0.85, 360.0].min, 150.0].max
    ry = [[sauthung * 0.40, 210.0].min, 110.0].max
    dir_b = (huong == 1) ? -1.0 : 1.0  # huong ve phia goc mu

    # Diem duong bao hinh chiec la / hat dau 16 dinh cuc bo quanh goc truc xoay
    local_pts = []
    16.times do |k|
      a = (2.0 * Math::PI * k) / 16.0
      # Hinh hat dau / chiec la om sat goc mu
      lx = dir_b * (rx * 0.48 + rx * 0.52 * Math.cos(a))
      ly = ry * Math.sin(a) + (Math.cos(a) > 0 ? 18.0 * Math.cos(a) : 0.0)
      local_pts << [x_pole + lx, y_pole + ly]
    end

    rot_deg = 68.0 * [[mo_cua.to_f / 100.0, 0.0].max, 1.0].min
    rot_ang = (huong == 1 ? -rot_deg : rot_deg).degrees

    [z0 + 55.0, z0 + h_in * 0.52].each_with_index do |zt, ti|
      gt = ents.add_group; gt.name = "Khay_Chiec_La_#{ti+1}"; gt.layer = tag
      # Day khay day 14mm
      f1 = gt.entities.add_face(local_pts.map { |px, py| [px.mm, py.mm, zt.mm] })
      if f1
        f1.reverse! if f1.normal.z < 0
        f1.pushpull(14.0.mm)
        paint_ents(gt.entities, mat_tray)
      end
      # Thanh lan can Inox quanh khay (cao +55mm)
      r_pts = local_pts.map { |px, py| [px.mm, py.mm, (zt + 58.0).mm] }
      r_pts.size.times do |k|
        p1 = r_pts[k]; p2 = r_pts[(k + 1) % r_pts.size]
        gt.entities.add_line(p1, p2)
      end
      if rot_deg.abs > 0.1
        gt.transformation = Geom::Transformation.rotation([x_pole.mm, y_pole.mm, zt.mm], [0, 0, 1], rot_ang)
      end
    end
    grp
  end

  def build_corner_cabinet(ents, tags, mats, cfg, ctx)
    is_wall   = (cfg["u01_loai_mod"].to_i == 3 || cfg["a02_he_tu"].to_i == 2)
    goc_kieu  = cfg["u02_goc_kieu"].to_i
    goc_kieu  = 3 unless [1, 2, 3].include?(goc_kieu)
    huong     = cfg["u05_goc_huong"].to_i
    rong      = ctx[:rong]; saupb = ctx[:saupb]; cao = ctx[:cao]
    cao_chan  = is_wall ? 0.0 : ctx[:cao_chan]
    day_van   = ctx[:day_van]; y0_thung = ctx[:y0_thung]; y_canh = ctx[:y_canh]
    z_top     = ctx[:z_top]; z_canh = ctx[:z_canh]; h_canh = ctx[:h_canh]
    is_go     = ctx[:is_go]; is_kinh = ctx[:is_kinh]; d_canh_go = ctx[:d_canh_go]
    wood_style= ctx[:wood_style]; p_w = ctx[:p_w]; ang_deg = ctx[:ang_deg]
    hien_bl   = ctx[:hien_bl]; bl_mep = ctx[:bl_mep]; so_dot = ctx[:so_dot]
    khe_trai  = ctx[:khe_trai]; khe_phai = ctx[:khe_phai]
    khe_giua  = ctx[:khe_giua] || 2.0
    loai_pc   = ctx[:loai_pc]; lui_pc = ctx[:lui_pc]; day_pc = ctx[:day_pc]
    day_kinh  = ctx[:day_kinh]; tru_k_p19 = ctx[:tru_k_p19]
    holes     = ctx[:holes]
    conn_l    = ctx[:conn_l] || []
    conn_r    = ctx[:conn_r] || []
    khau_xa   = [ctx[:khau_xa].to_f, 0.0].max
    kt_h      = [ctx[:kt_h].to_f, 0.0].max
    kt_d      = (kt_h > 0.5) ? [ctx[:kt_d].to_f, 0.0].max : 0.0

    ket_cau   = cfg["m03_ket_cau"].to_i
    ket_cau   = 4 if ket_cau < 1 || ket_cau > 7 || ket_cau == 6
    so_xa     = cfg["m04_so_xa"].to_i
    rong_xa   = [cfg["m06_rong_xa"].to_f, 20.0].max
    huong_xa  = (cfg["m07_huong_xa"].to_i == 1) ? 1 : 2
    nockin    = is_wall || (so_xa == 3)

    sx_def = is_wall ? 350.0 : 600.0
    sx = [[cfg["u03_goc_sau_x"].to_f, 180.0].max, (goc_kieu == 3 ? (rong - 220.0) : (rong - 120.0))].min
    sy = [[cfg["u04_goc_sau_y"].to_f, 180.0].max, saupb - 120.0].min if goc_kieu != 3
    sy ||= saupb
    sx = [sx_def, rong - 150.0].min if sx <= 0.1

    tag_thung = tags["01_Thung_Tu"]
    tag_hau   = tags["02_Hau_Tu"]
    z_hoi_0   = cao_chan + day_van

    if goc_kieu == 3
      sauthung   = [saupb - y0_thung, 80.0].max
      dtrum      = [4, 5, 7].include?(ket_cau)
      sauhoi     = [2, 5, 7].include?(ket_cau) ? (sauthung - day_van) : sauthung
      hoi_z0     = cao_chan + (dtrum ? day_van : 0.0)
      hoi_z1     = z_top - ((dtrum && nockin) ? day_van : 0.0)
      day_x      = dtrum ? 0.0 : day_van
      day_lx     = dtrum ? rong : (rong - 2.0 * day_van)
      day_ly     = (ket_cau == 7) ? sauthung : sauhoi
      noc_ly     = (ket_cau == 7) ? sauthung : sauhoi

      xa_d       = [74.0, sauhoi - day_van - 10.0].min
      y_mat_canh = ctx[:y_mat_canh] || y_canh
      mo_cua     = ctx[:mo_cua].to_f
      pk_dong    = ctx[:pk_dong].to_i

      kh_xa_b = nockin ? 0.0 : [khau_xa, [sauhoi - day_van - (huong_xa == 1 ? rong_xa : day_van) - 10.0, 0.0].max].min
      g_ht = add_side_panel(ents, "Hoi_Trai", tag_thung, mats[:thung], 0.0,            day_van, y0_thung, sauhoi, hoi_z0, hoi_z1, kt_h, kt_d, [])
      g_hp = add_side_panel(ents, "Hoi_Phai", tag_thung, mats[:thung], rong - day_van, day_van, y0_thung, sauhoi, hoi_z0, hoi_z1, kt_h, kt_d, [])
      g_dy = add_box(ents, "Day_Tu",   tag_thung, mats[:thung], day_x,          y0_thung, cao_chan, day_lx, day_ly, day_van)

      g_nc = nil
      if nockin
        nc_x  = dtrum ? 0.0 : day_van
        nc_lx = dtrum ? rong : (rong - 2.0 * day_van)
        g_nc  = add_box(ents, "Noc_Tu", tag_thung, mats[:thung], nc_x, y0_thung, z_top - day_van, nc_lx, noc_ly, day_van)
      elsif so_xa >= 1
        if huong_xa == 2
          add_box(ents, "Xa_Truoc_Doc", tag_thung, mats[:thung], day_van, y0_thung + kh_xa_b, z_top - rong_xa, rong - 2.0 * day_van, day_van, rong_xa)
        else
          add_box(ents, "Xa_Truoc_Ngang", tag_thung, mats[:thung], day_van, y0_thung + kh_xa_b, z_top - day_van, rong - 2.0 * day_van, rong_xa, day_van)
        end
      end

      hx  = [2, 5, 7].include?(ket_cau) ? 0.0 : day_van
      hlx = [2, 5, 7].include?(ket_cau) ? rong : (rong - 2.0 * day_van)
      hy  = (ket_cau == 3) ? (saupb - 15.0 - day_van) : (saupb - day_van)
      hz  = [2, 5].include?(ket_cau) ? cao_chan : (cao_chan + day_van)
      hlz = if [2, 5].include?(ket_cau)
              z_top - cao_chan
            elsif ket_cau == 7
              z_top - cao_chan - day_van - (nockin ? day_van : 0.0)
            else
              z_top - cao_chan - day_van - ((nockin || (so_xa == 2 && huong_xa == 1)) ? day_van : 0.0)
            end
      g_ha = add_box(ents, "Hau_Tu", tag_hau, mats[:hau], hx, hy, hz, hlx, day_van, hlz)

      c3_meta = {
        rong: rong, saupb: saupb, day_van: day_van,
        y0_thung: y0_thung, y_back_carc: y0_thung + sauhoi, y_hau_in: hy, has_hau: !g_ha.nil?,
        z_in0: cao_chan + day_van, z_in1: (nockin ? (z_top - day_van) : z_top), cao_chan: cao_chan, z_top: z_top,
        day_x0: day_x, day_x1: day_x + day_lx, day_y0: y0_thung, day_y1: y0_thung + day_ly,
        noc_x0: (dtrum ? 0.0 : day_van), noc_x1: (dtrum ? rong : rong - day_van), noc_y0: y0_thung, noc_y1: y0_thung + noc_ly,
        hau_x0: hx, hau_x1: hx + hlx, hau_z0: hz, hau_z1: hz + hlz,
        hoi_y0: y0_thung, hoi_y1: y0_thung + sauhoi, hoi_z0: hoi_z0, hoi_z1: hoi_z1
      }
      c3_regs = holes.empty? ? [] : infer_notch_regions(holes, c3_meta)

      if !nockin && so_xa == 2
        xs_z0_c3 = (huong_xa == 2) ? (z_top - rong_xa) : (z_top - day_van)
        segs_c3 = trim_rear_rail_segments(day_van, rong - day_van, xs_z0_c3, z_top, day_van, c3_regs)
        segs_c3.each_with_index do |(xs_x0, xs_x1), s_idx|
          xs_lx = xs_x1 - xs_x0
          next if xs_lx <= 10.0
          sfx_s = (segs_c3.size > 1) ? "_#{s_idx + 1}" : ""
          if huong_xa == 2
            xs_y = [2, 5, 7].include?(ket_cau) ? (y0_thung + sauhoi - day_van) : (ket_cau == 3 ? (saupb - 15.0 - 2.0 * day_van) : (saupb - 2.0 * day_van))
            add_box(ents, "Xa_Sau_Doc#{sfx_s}", tag_thung, mats[:thung], xs_x0, xs_y, z_top - rong_xa, xs_lx, day_van, rong_xa)
          else
            add_box(ents, "Xa_Sau_Ngang#{sfx_s}", tag_thung, mats[:thung], xs_x0, y0_thung + sauhoi - rong_xa, z_top - day_van, xs_lx, rong_xa, day_van)
          end
        end
      end

      bl_mode   = cfg["u18_goc_banle"].to_i
      bl_mode   = 1 unless [1, 2, 3].include?(bl_mode)
      phao_mode = cfg["u19_goc_phao"].to_i
      phao_mode = 1 unless [0, 1, 2].include?(phao_mode)
      w_phao    = (phao_mode > 0) ? [[cfg["u20_goc_rong_phao"].to_f, 18.0].max, 150.0].min : 0.0
      pk_mode   = cfg["u21_goc_canh_pk"].to_i
      pk_mode   = 1 unless [1, 2, 3, 4].include?(pk_mode)
      pk_mode   = 1 if is_wall && pk_mode > 2

      rc_in      = cfg["u17_goc_rong_canh"].to_f
      w_door_nom = (rc_in >= 150.0) ? rc_in : [rong - sx - w_phao, 250.0].max
      w_door_nom = [[w_door_nom, 180.0].max, rong - 200.0].min
      bl_sub     = (bl_mode == 1) ? (2.0 * day_van) : (bl_mode == 2 ? (1.5 * day_van) : day_van)
      lot_long   = [w_door_nom - bl_sub, 120.0].max
      w_door     = [w_door_nom - khe_trai - khe_phai, 120.0].max

      z_bit_top  = if nockin
                     z_top - day_van
                   elsif so_xa >= 1 && huong_xa == 2
                     z_top - [rong_xa, kt_h].max
                   elsif so_xa >= 1 && huong_xa == 1
                     z_top - [day_van, kt_h].max
                   else
                     z_top - kt_h
                   end
      h_bit      = [z_bit_top - z_hoi_0, 50.0].max
      st_v_rail  = (!nockin && so_xa >= 1 && huong_xa == 2)
      z_st_top   = (nockin || (so_xa >= 1 && huong_xa == 1)) ? (z_top - day_van) : z_top
      st_notch_d = st_v_rail ? [kh_xa_b + day_van, kt_d].max : (kt_h > 0.5 ? kt_d : 0.0)
      st_notch_h = st_v_rail ? [rong_xa, kt_h].max : (kt_h > 0.5 ? [kt_h - (z_top - z_st_top), 0.0].max : 0.0)
      st_has_n   = (!nockin && st_notch_d > 0.5 && st_notch_h > 0.5)
      hinge_zs   = (h_canh >= 900.0) ? [bl_mep, h_canh / 2.0, h_canh - bl_mep] : [bl_mep, h_canh - bl_mep]

      if huong == 1
        x_xa_r   = (rong - day_van) - lot_long
        x_xa_l   = x_xa_r - day_van
        w_bit    = [x_xa_l - day_van, 20.0].max
        x_door_r = rong - khe_phai
        x_door_l = x_door_r - w_door
        x_open0  = x_xa_r; x_open1 = rong - day_van
        x_blind0 = day_van; x_blind1 = x_xa_l
        add_box(ents, "Tam_Op_Bit_Goc", tag_thung, mats[:thung], day_van, y0_thung, z_hoi_0, w_bit, day_van, h_bit)
        add_blind_corner_stile(ents, "Xa_Bat_Canh", tag_thung, mats[:thung], x_xa_l, day_van, y0_thung, xa_d, z_hoi_0, z_st_top, !st_has_n, st_notch_h, st_notch_d)
      else
        x_xa_l   = day_van + lot_long
        x_xa_r   = x_xa_l + day_van
        w_bit    = [(rong - day_van) - x_xa_r, 20.0].max
        x_door_l = khe_trai
        x_door_r = x_door_l + w_door
        x_open0  = day_van; x_open1 = x_xa_l
        x_blind0 = x_xa_r; x_blind1 = rong - day_van
        add_box(ents, "Tam_Op_Bit_Goc", tag_thung, mats[:thung], x_xa_r, y0_thung, z_hoi_0, w_bit, day_van, h_bit)
        add_blind_corner_stile(ents, "Xa_Bat_Canh", tag_thung, mats[:thung], x_xa_l, day_van, y0_thung, xa_d, z_hoi_0, z_st_top, !st_has_n, st_notch_h, st_notch_d)
      end

      if (pk_mode == 1 || pk_mode == 2) && so_dot > 0
        span_z = z_top - cao_chan - 2.0 * day_van
        dot_d  = [hy - (y0_thung + xa_d + 5.0), 60.0].max
        so_dot.times do |i|
          dz = cao_chan + day_van + (span_z / (so_dot + 1.0)) * (i + 1) - day_van / 2.0
          add_box(ents, "Dot_Goc_#{i+1}", tag_thung, mats[:thung], day_van, y0_thung + xa_d + 5.0, dz, rong - 2.0 * day_van, dot_d, day_van)
        end
      end

      carve_panel_cutouts(g_dy, :z, cao_chan,      day_van, day_x, day_x + day_lx, y0_thung, y0_thung + day_ly, holes.select { |h| h["vt"] == "day" }, mats[:khoet_lo])
      carve_panel_cutouts(g_nc, :z, z_top-day_van, day_van, (dtrum ? 0.0 : day_van), (dtrum ? rong : rong - day_van), y0_thung, y0_thung + noc_ly, holes.select { |h| h["vt"] == "noc" }, mats[:khoet_lo]) if g_nc
      carve_panel_cutouts(g_ha, :y, hy,            day_van, hx, hx + hlx, hz, hz + hlz, holes.select { |h| h["vt"] == "hau" }, mats[:khoet_lo])
      carve_panel_cutouts(g_ht, :x, 0.0,           day_van, y0_thung, y0_thung + sauhoi, hoi_z0, hoi_z1, holes.select { |h| h["vt"] == "hoi_trai" }, mats[:khoet_lo])
      carve_panel_cutouts(g_hp, :x, rong-day_van,  day_van, y0_thung, y0_thung + sauhoi, hoi_z0, hoi_z1, holes.select { |h| h["vt"] == "hoi_phai" }, mats[:khoet_lo])
      unless holes.empty?
        c3_regs = build_notch_infill_panels(ents, tags, mats, holes, c3_meta)
        unless c3_regs.empty?
          ents.grep(Sketchup::Group).select { |g| g.name.start_with?("Dot_Goc_") }.each do |gd|
            carve_shelf_for_notches(gd, gd.bounds.min.z.to_mm, day_van, day_van, rong - day_van, y0_thung + xa_d + 5.0, hy, c3_regs)
          end
        end
      end
      apply_wall_hanging_hardware(ents, tags, mats, g_ha, cfg, rong, saupb, y0_thung, z_top, nockin, day_van, hx, hlx, hy, hz, hlz) if is_wall
      carve_connector_holes(g_ht, 0.0,  day_van, conn_l, mats[:lien_ket]) unless conn_l.empty?
      carve_connector_holes(g_hp, rong, day_van, conn_r, mats[:lien_ket]) unless conn_r.empty?

      if phao_mode > 0 && w_phao > 5.0
        x_phao = (huong == 1) ? [x_door_l - khe_giua - w_phao, 0.0].max : [x_door_r + khe_giua, rong - w_phao].min
        d_phao = is_kinh ? 19.0 : d_canh_go
        y_ph   = is_kinh ? y_mat_canh : y_canh
        if is_kinh
          add_glass_molding_19(ents, "Phao_Thoat_Goc_19", tags["08_Phao_Thoat_Canh"], mats[:nhom_phao], mats[:kinh_phao], x_phao, y_ph, z_canh, w_phao, h_canh, day_kinh, tru_k_p19)
        else
          add_box(ents, "Phao_Thoat_Goc", tags["08_Phao_Thoat_Canh"], mats[:phao_go], x_phao, y_ph, z_canh, w_phao, d_phao, h_canh)
        end
        if phao_mode == 2
          x_wing = (huong == 1) ? x_phao : (x_phao + w_phao - d_phao)
          mat_w  = is_kinh ? mats[:nhom_phao] : mats[:phao_go]
          add_box(ents, "Phao_Thoat_Goc_CanhL", tags["08_Phao_Thoat_Canh"], mat_w, x_wing, y_ph - w_phao, z_canh, d_phao, w_phao, h_canh)
        end
      end

      if pk_mode == 3
        ratio_m = [[mo_cua / 100.0, 0.0].max, 1.0].min
        pull_f  = [[sauthung - 110.0, 390.0].min, 150.0].max * ratio_m
        if is_go
          add_wood_door(ents, "Canh_Goc_LienHoan", tags, mats, :drawer, wood_style, x_door_l, y_canh - pull_f, z_canh, w_door, h_canh, d_canh_go, 0.0, false, [], cfg)
        elsif is_kinh
          add_glass_door(ents, "Canh_Goc_LienHoan", tags, mats, :drawer, p_w, x_door_l, y_canh - pull_f, z_canh, w_door, h_canh, 0.0, cfg, [])
        end
        # V50.2: Bo phu kien 3D goc lien hoan -> chi khoan dinh vi lo bat ray day CNC
        if hien_bl && respond_to?(:add_cnc_mounting_holes_3d)
          mc_holes = [
            { "panel" => "bottom", "y" => 60.0,  "z" => 0.0, "d" => 5.0, "depth" => 12.0, "x_off" => 60.0, "note" => "Goc lien hoan T" },
            { "panel" => "bottom", "y" => 260.0, "z" => 0.0, "d" => 5.0, "depth" => 12.0, "x_off" => 60.0, "note" => "Goc lien hoan G" },
            { "panel" => "bottom", "y" => 440.0, "z" => 0.0, "d" => 5.0, "depth" => 12.0, "x_off" => 60.0, "note" => "Goc lien hoan S" }
          ]
          add_cnc_mounting_holes_3d(ents, "Lo_CNC_PK_GocLienHoan", tags["06_Ban_Le_CNC"], mats[:cup_cnc], day_van, rong - day_van, y0_thung, z_hoi_0, mc_holes)
        end
      else
        if pk_mode == 1
          door_side = (huong == 1) ? :left : :right
          door_px   = (huong == 1) ? x_door_l : x_door_r
          plate_x   = (huong == 1) ? x_xa_r : x_xa_l
          plate_dir = (huong == 1) ? -1 : 1
        else
          door_side = (huong == 1) ? :right : :left
          door_px   = (huong == 1) ? x_door_r : x_door_l
          plate_x   = (huong == 1) ? (rong - day_van) : day_van
          plate_dir = (huong == 1) ? 1 : -1
        end
        if is_go
          add_wood_door(ents, "Canh_Goc_Mu", tags, mats, door_side, wood_style, door_px, y_canh, z_canh, w_door, h_canh, d_canh_go, ang_deg, hien_bl, hinge_zs, cfg)
        elsif is_kinh
          add_glass_door(ents, "Canh_Goc_Mu", tags, mats, door_side, p_w, door_px, y_canh, z_canh, w_door, h_canh, ang_deg, cfg, hinge_zs)
        end
        if hien_bl && (is_go || is_kinh)
          hinge_zs.each_with_index do |zh, idx|
            add_hinge_plate(ents, "Lo_De_BL_Goc_#{idx+1}", tags["06_Ban_Le_CNC"], mats[:cup_cnc], plate_x, y0_thung + 37.0, z_canh + zh, plate_dir)
          end
        end
        if pk_mode == 4 && hien_bl && respond_to?(:add_cnc_mounting_holes_3d)
          # V50.2: Bo phu kien 3D LeMans -> chi khoan dinh vi lo truc xoay CNC
          lm_holes = [
            { "panel" => "bottom", "y" => 80.0, "z" => 0.0, "d" => 5.0, "depth" => 12.0, "x_off" => 80.0, "note" => "Truc LeMans Duoi" },
            { "panel" => "top",    "y" => 80.0, "z" => [z_top - z_hoi_0 - day_van, 100.0].max, "d" => 5.0, "depth" => 12.0, "x_off" => 80.0, "note" => "Truc LeMans Tren" }
          ]
          add_cnc_mounting_holes_3d(ents, "Lo_CNC_PK_LeMans", tags["06_Ban_Le_CNC"], mats[:cup_cnc], day_van, rong - day_van, y0_thung, z_hoi_0, lm_holes)
        end
      end

      if cao_chan > 0.5
        cao_pc_in = ctx[:cao_pc_in].to_f
        h_pchan   = (cao_pc_in > 0.5) ? cao_pc_in : cao_chan
        pc_nk19   = is_kinh && (loai_pc == 1 || loai_pc == 4)
        day_pc_e  = pc_nk19 ? 19.0 : day_pc
        ly_f, ly_b = compute_leg_y_positions(cfg, y0_thung, saupb, lui_pc, day_pc_e)
        lx_l, lx_r = compute_leg_x_positions(cfg, rong)
        leg_list = [
          ["Chan_TT", lx_l, ly_f, 0.0], ["Chan_TP", lx_r, ly_f, 180.0],
          ["Chan_ST", lx_l, ly_b, 0.0], ["Chan_SP", lx_r, ly_b, 180.0]
        ]
        if rong >= 1000.0
          xm = rong / 2.0 - 52.0
          leg_list << ["Chan_GT", xm, ly_f, 0.0]
          leg_list << ["Chan_GS", xm, ly_b, 0.0]
        end
        leg_list = filter_legs_for_notches(leg_list, cao_chan, ly_f + 56.0, c3_regs) unless c3_regs.empty?
        leg_list.each { |ln, lx, ly, lr| add_plastic_leg(ents, ln, tags["03_Chan_Nhua"], mats[:chan_nhua], lx, ly, cao_chan, lr) }
        carve_leg_holes_on_bottom(g_dy, cao_chan, leg_list, mats[:cup_cnc])
        if loai_pc > 0 && h_pchan > 0.5
          if pc_nk19
            add_glass_molding_19(ents, "Phao_Chan_NhomKinh_19", tags["03_Phao_Chan"], mats[:nhom_phao], mats[:kinh_phao], 0.0, y0_thung + lui_pc, 0.0, rong, h_pchan, day_kinh, tru_k_p19)
          else
            mat_pc = (loai_pc == 2 ? mats[:phao_nhom] : (loai_pc == 3 ? mats[:phao_pvc] : mats[:phao_go]))
            add_box(ents, "Phao_Chan", tags["03_Phao_Chan"], mat_pc, 0.0, y0_thung + lui_pc, 0.0, rong, day_pc, h_pchan)
          end
        end
      end
      return
    end

    if goc_kieu == 2
      dx = [rong - sx, 50.0].max; dy = [saupb - sy, 50.0].max
      diag_len = Math.hypot(dx, dy)
      return if diag_len < 120.0
      z_w1     = z_top - (nockin ? day_van : 0.0)
      hz_wall  = [z_w1 - z_hoi_0, 50.0].max
      xa_d     = 74.0
      so_canh  = cfg["u28_vat_so_canh"].to_i
      so_canh  = 1 unless [1, 2, 3].include?(so_canh)
      thu_canh = [[cfg["u29_vat_thu_canh"].to_f, 0.0].max, 60.0].min
      hz_vat   = (h_canh >= 900.0) ? [bl_mep, h_canh / 2.0, h_canh - bl_mep] : [bl_mep, h_canh - bl_mep]

      if huong == 1
        x1_in = [sx - y0_thung * (diag_len / dy), 80.0].max
        y2_in = [(saupb - sy) + y0_thung * (diag_len / dx), saupb - 80.0].min
        dxi = [rong - x1_in, 50.0].max; dyi = [y2_in, 50.0].max
        k   = dyi / dxi
        x_d1 = x1_in + day_van / k
        x_d2 = x1_in + (2.0 * day_van) / k
        y_d2 = y2_in - day_van * k
        y_d3 = y2_in - (2.0 * day_van) * k

        poly_c = [[0.0, 0.0], [x1_in, 0.0], [rong, y2_in], [rong, saupb], [0.0, saupb]]
        g_dy = add_poly_slab_z(ents, "Day_Goc_Vat", tag_thung, mats[:thung], poly_c, cao_chan, day_van)
        g_nc = nockin ? add_poly_slab_z(ents, "Noc_Goc_Vat", tag_thung, mats[:thung], poly_c, z_top - day_van, day_van) : nil
        li = Math.hypot(dxi, dyi); ux = dxi / li; uy = dyi / li; nx = -uy; ny = ux
        kh_xa_d  = nockin ? 0.0 : [khau_xa, 60.0].min
        has_nd   = (!nockin && kt_h > 0.5 && kt_d > 0.5)
        rail_d   = (huong_xa == 1) ? rong_xa : day_van
        xa_d_eff = [xa_d, kh_xa_d + rail_d + 18.0].max
        ht_lo = [[0.0, 0.0], [x1_in, 0.0], [x_d1, day_van], [0.0, day_van]]
        hp_lo = [[rong - day_van, y_d2], [rong, y2_in], [rong, saupb], [rong - day_van, saupb]]

        if has_nd
          dx_s = kt_d * (li / dyi); dy_s = kt_d * (li / dxi)
          ht_hi = [[0.0, 0.0], [[x1_in - dx_s, day_van + 5.0].max, 0.0], [[x_d1 - dx_s, day_van + 5.0].max, day_van], [0.0, day_van]]
          hp_hi = [[rong - day_van, [y_d2 + dy_s, saupb - day_van - 5.0].min], [rong, [y2_in + dy_s, saupb - day_van - 5.0].min], [rong, saupb], [rong - day_van, saupb]]
          g_ht = add_notched_poly_slab_z(ents, "Hoi_Truoc_Trai", tag_thung, mats[:thung], ht_lo, ht_hi, z_hoi_0, z_w1, kt_h)
          g_hp = add_notched_poly_slab_z(ents, "Hoi_Phai",       tag_thung, mats[:thung], hp_lo, hp_hi, z_hoi_0, z_w1, kt_h)
        else
          g_ht = add_poly_slab_z(ents, "Hoi_Truoc_Trai", tag_thung, mats[:thung], ht_lo, z_hoi_0, hz_wall)
          g_hp = add_poly_slab_z(ents, "Hoi_Phai",       tag_thung, mats[:thung], hp_lo, z_hoi_0, hz_wall)
        end
        g_hs = add_box(ents, "Hau_Sau",  tag_hau, mats[:hau], day_van, saupb - day_van, z_hoi_0, rong - 2.0 * day_van, day_van, hz_wall)
        g_hb = add_box(ents, "Hau_Trai", tag_hau, mats[:hau], 0.0, day_van, z_hoi_0, day_van, saupb - day_van, hz_wall)

        # 2 thanh xa dung bat ban le vuong goc 90 do voi mat canh cheo (huong doc theo phap tuyen n)
        s_a = (x_d1 - x1_in) * ux + day_van * uy
        s_b = (rong - day_van - x1_in) * ux + y_d2 * uy
        s_l0 = s_a;           s_l1 = s_a + day_van
        s_r0 = s_b - day_van; s_r1 = s_b
        st_l_x = x1_in + s_l0 * ux; st_l_y = s_l0 * uy
        st_r_x = x1_in + s_r0 * ux; st_r_y = s_r0 * uy
        add_oriented_stile(ents, "Xa_Bat_Canh_Trai", tag_thung, mats[:thung], st_l_x, st_l_y, ux, uy, nx, ny, day_van, xa_d_eff, z_hoi_0, z_w1, (has_nd ? kt_h : 0.0), (has_nd ? kt_d : 0.0))
        add_oriented_stile(ents, "Xa_Bat_Canh_Phai", tag_thung, mats[:thung], st_r_x, st_r_y, ux, uy, nx, ny, day_van, xa_d_eff, z_hoi_0, z_w1, (has_nd ? kt_h : 0.0), (has_nd ? kt_d : 0.0))

        # Thanh xa truoc tren (doc/ngang) ghep vuong goc 90 do lot giua 2 thanh Xa_Bat_Canh (tu dong lui theo khau_xa)
        if !nockin && so_xa >= 1 && (s_r0 - s_l1) > 20.0
          t0x = x1_in + s_l1 * ux + kh_xa_d * nx; t0y = s_l1 * uy + kh_xa_d * ny
          t1x = x1_in + s_r0 * ux + kh_xa_d * nx; t1y = s_r0 * uy + kh_xa_d * ny
          if huong_xa == 2
            rp = [[t0x, t0y], [t1x, t1y], [t1x + day_van * nx, t1y + day_van * ny], [t0x + day_van * nx, t0y + day_van * ny]]
            add_poly_slab_z(ents, "Xa_Truoc_Vat_Doc", tag_thung, mats[:thung], rp, z_top - rong_xa, rong_xa)
          else
            rp = [[t0x, t0y], [t1x, t1y], [t1x + rong_xa * nx, t1y + rong_xa * ny], [t0x + rong_xa * nx, t0y + rong_xa * ny]]
            add_poly_slab_z(ents, "Xa_Truoc_Vat_Ngang", tag_thung, mats[:thung], rp, z_top - day_van, day_van)
          end
        end

        if so_dot > 0
          span_z = z_top - cao_chan - 2.0 * day_van
          t_sh = xa_d_eff + 2.0
          x_sh = [x_d1 - t_sh * (li / dyi), day_van + 20.0].max
          y_sh = [y_d2 + t_sh * (li / dxi), saupb - day_van - 20.0].min
          poly_d = [[day_van, day_van], [x_sh, day_van], [rong - day_van, y_sh], [rong - day_van, saupb - day_van], [day_van, saupb - day_van]]
          so_dot.times do |i|
            dz = cao_chan + day_van + (span_z / (so_dot + 1.0)) * (i + 1) - day_van / 2.0
            add_poly_slab_z(ents, "Dot_Goc_Vat_#{i+1}", tag_thung, mats[:thung], poly_d, dz, day_van)
          end
        end

        carve_panel_cutouts(g_dy, :z, cao_chan,        day_van, 0.0, rong, 0.0, saupb, holes.select { |h| h["vt"] == "day" }, mats[:khoet_lo])
        carve_panel_cutouts(g_nc, :z, z_top - day_van, day_van, 0.0, rong, 0.0, saupb, holes.select { |h| h["vt"] == "noc" }, mats[:khoet_lo]) if g_nc
        carve_panel_cutouts(g_hs, :y, saupb - day_van, day_van, day_van, rong - day_van, z_hoi_0, z_w1, holes.select { |h| h["vt"] == "hau" }, mats[:khoet_lo])
        carve_panel_cutouts(g_hb, :x, 0.0,             day_van, day_van, saupb, z_hoi_0, z_w1, holes.select { |h| h["vt"] == "hoi_trai" }, mats[:khoet_lo])
        carve_panel_cutouts(g_hp, :x, rong - day_van,  day_van, y2_in, saupb, z_hoi_0, z_w1, holes.select { |h| h["vt"] == "hoi_phai" }, mats[:khoet_lo])
        carve_panel_cutouts(g_ht, :y, 0.0,             day_van, 0.0, x1_in, z_hoi_0, z_w1, holes.select { |h| h["vt"] == "hoi_truoc" }, mats[:khoet_lo])
        unless holes.empty?
          c2_meta = {
            rong: rong, saupb: saupb, day_van: day_van,
            y0_thung: 0.0, y_back_carc: saupb, y_hau_in: saupb - day_van, has_hau: true,
            z_in0: z_hoi_0, z_in1: z_w1, cao_chan: cao_chan, z_top: z_top,
            day_x0: 0.0, day_x1: rong, day_y0: 0.0, day_y1: saupb,
            noc_x0: 0.0, noc_x1: rong, noc_y0: 0.0, noc_y1: saupb,
            hau_x0: day_van, hau_x1: rong - day_van, hau_z0: z_hoi_0, hau_z1: z_w1,
            hoi_y0: day_van, hoi_y1: saupb, hoi_z0: z_hoi_0, hoi_z1: z_w1
          }
          c2_regs = build_notch_infill_panels(ents, tags, mats, holes, c2_meta)
          unless c2_regs.empty?
            ents.grep(Sketchup::Group).select { |g| g.name.start_with?("Dot_Goc_Vat_") }.each do |gd|
              carve_shelf_for_notches(gd, gd.bounds.min.z.to_mm, day_van, day_van, rong - day_van, day_van, saupb - day_van, c2_regs)
            end
          end
        end
        apply_wall_hanging_hardware(ents, tags, mats, g_hs, cfg, rong, saupb, day_van, z_top, nockin, day_van, day_van, rong - 2.0 * day_van, saupb - day_van, z_hoi_0, hz_wall) if is_wall
        carve_connector_holes(g_hb, 0.0,  day_van, conn_l, mats[:lien_ket]) unless conn_l.empty?
        carve_connector_holes(g_hp, rong, day_van, conn_r, mats[:lien_ket]) unless conn_r.empty?

        theta = Math.atan2(dy, dx)
        ux_d = dx / diag_len; uy_d = dy / diag_len
        nx_d = -uy_d; ny_d = ux_d
        w_tot = [diag_len - khe_trai - khe_phai - 2.0 * thu_canh, 100.0].max
        dx_l = sx + (khe_trai + thu_canh) * ux_d + y_canh * nx_d
        dy_l = 0.0 + (khe_trai + thu_canh) * uy_d + y_canh * ny_d
        dx_r = dx_l + w_tot * ux_d
        dy_r = dy_l + w_tot * uy_d

        mk_vd = lambda do |nm, sd, ww, px_w, py_w|
          dg = if is_go
                 add_wood_door(ents, nm, tags, mats, sd, wood_style, 0.0, 0.0, 0.0, ww, h_canh, d_canh_go, ang_deg, hien_bl, hz_vat, cfg)
               elsif is_kinh
                 add_glass_door(ents, nm, tags, mats, sd, p_w, 0.0, 0.0, 0.0, ww, h_canh, ang_deg, cfg, hz_vat)
               end
          if dg
            dg.transformation = Geom::Transformation.translation([px_w.mm, py_w.mm, z_canh.mm]) *
                                Geom::Transformation.rotation([0,0,0], [0,0,1], theta) * dg.transformation
          end
        end
        if so_canh == 3
          wd = [(w_tot - khe_giua) / 2.0, 60.0].max
          mk_vd.call("Canh_Goc_Vat_Trai", :left,  wd, dx_l, dy_l)
          mk_vd.call("Canh_Goc_Vat_Phai", :right, wd, dx_r, dy_r)
        elsif so_canh == 2
          mk_vd.call("Canh_Goc_Vat_Phai", :right, w_tot, dx_r, dy_r)
        else
          mk_vd.call("Canh_Goc_Vat_Trai", :left,  w_tot, dx_l, dy_l)
        end
        if hien_bl && (is_go || is_kinh)
          if so_canh == 1 || so_canh == 3
            bl_tx = x1_in + s_l1 * ux + 37.0 * nx; bl_ty = s_l1 * uy + 37.0 * ny
            hz_vat.each_with_index { |zh, idx| add_angled_hinge_plate(ents, "De_BL_Vat_T#{idx+1}", tags["06_Ban_Le_CNC"], mats[:cup_cnc], bl_tx, bl_ty, z_canh + zh, -ux, -uy) }
          end
          if so_canh == 2 || so_canh == 3
            bl_px = x1_in + s_r0 * ux + 37.0 * nx; bl_py = s_r0 * uy + 37.0 * ny
            hz_vat.each_with_index { |zh, idx| add_angled_hinge_plate(ents, "De_BL_Vat_P#{idx+1}", tags["06_Ban_Le_CNC"], mats[:cup_cnc], bl_px, bl_py, z_canh + zh, ux, uy) }
          end
        end
      else
        x2_in = [(rong - sx) + y0_thung * (diag_len / dy), rong - 80.0].min
        y1_in = [(saupb - sy) + y0_thung * (diag_len / dx), saupb - 80.0].min
        k = [y1_in, 50.0].max / [x2_in, 50.0].max
        y_d1 = y1_in - day_van * k
        y_d2 = y1_in - 2.0 * day_van * k
        x_d2 = x2_in - day_van / k
        x_d3 = x2_in - 2.0 * day_van / k

        poly_c = [[0.0, y1_in], [x2_in, 0.0], [rong, 0.0], [rong, saupb], [0.0, saupb]]
        g_dy = add_poly_slab_z(ents, "Day_Goc_Vat", tag_thung, mats[:thung], poly_c, cao_chan, day_van)
        g_nc = nockin ? add_poly_slab_z(ents, "Noc_Goc_Vat", tag_thung, mats[:thung], poly_c, z_top - day_van, day_van) : nil
        li = Math.hypot(x2_in, y1_in); ux = x2_in / li; uy = -y1_in / li; nx = -uy; ny = ux
        kh_xa_d  = nockin ? 0.0 : [khau_xa, 60.0].min
        has_nd   = (!nockin && kt_h > 0.5 && kt_d > 0.5)
        rail_d   = (huong_xa == 1) ? rong_xa : day_van
        xa_d_eff = [xa_d, kh_xa_d + rail_d + 18.0].max
        hp_lo = [[x_d2, day_van], [x2_in, 0.0], [rong, 0.0], [rong, day_van]]
        ht_lo = [[0.0, y1_in], [day_van, y_d1], [day_van, saupb], [0.0, saupb]]

        if has_nd
          dy_s = kt_d * (li / [x2_in, 50.0].max); dx_s = kt_d * (li / [y1_in, 50.0].max)
          ht_hi = [[0.0, [y1_in + dy_s, saupb - day_van - 5.0].min], [day_van, [y_d1 + dy_s, saupb - day_van - 5.0].min], [day_van, saupb], [0.0, saupb]]
          hp_hi = [[[x_d2 + dx_s, rong - day_van - 5.0].min, day_van], [[x2_in + dx_s, rong - day_van - 5.0].min, 0.0], [rong, 0.0], [rong, day_van]]
          g_hp = add_notched_poly_slab_z(ents, "Hoi_Truoc_Phai", tag_thung, mats[:thung], hp_lo, hp_hi, z_hoi_0, z_w1, kt_h)
          g_ht = add_notched_poly_slab_z(ents, "Hoi_Trai",       tag_thung, mats[:thung], ht_lo, ht_hi, z_hoi_0, z_w1, kt_h)
        else
          g_hp = add_poly_slab_z(ents, "Hoi_Truoc_Phai", tag_thung, mats[:thung], hp_lo, z_hoi_0, hz_wall)
          g_ht = add_poly_slab_z(ents, "Hoi_Trai",       tag_thung, mats[:thung], ht_lo, z_hoi_0, hz_wall)
        end
        g_hs = add_box(ents, "Hau_Sau",  tag_hau, mats[:hau], day_van, saupb - day_van, z_hoi_0, rong - 2.0 * day_van, day_van, hz_wall)
        g_hb = add_box(ents, "Hau_Phai", tag_hau, mats[:hau], rong - day_van, day_van, z_hoi_0, day_van, saupb - day_van, hz_wall)

        # 2 thanh xa dung bat ban le vuong goc 90 do voi mat canh cheo (huong doc theo phap tuyen n)
        s_a = day_van * ux + (y_d1 - y1_in) * uy
        s_b = x_d2 * ux + (day_van - y1_in) * uy
        s_l0 = s_a;           s_l1 = s_a + day_van
        s_r0 = s_b - day_van; s_r1 = s_b
        st_l_x = s_l0 * ux; st_l_y = y1_in + s_l0 * uy
        st_r_x = s_r0 * ux; st_r_y = y1_in + s_r0 * uy
        add_oriented_stile(ents, "Xa_Bat_Canh_Trai", tag_thung, mats[:thung], st_l_x, st_l_y, ux, uy, nx, ny, day_van, xa_d_eff, z_hoi_0, z_w1, (has_nd ? kt_h : 0.0), (has_nd ? kt_d : 0.0))
        add_oriented_stile(ents, "Xa_Bat_Canh_Phai", tag_thung, mats[:thung], st_r_x, st_r_y, ux, uy, nx, ny, day_van, xa_d_eff, z_hoi_0, z_w1, (has_nd ? kt_h : 0.0), (has_nd ? kt_d : 0.0))

        # Thanh xa truoc tren (doc/ngang) ghep vuong goc 90 do lot giua 2 thanh Xa_Bat_Canh (tu dong lui theo khau_xa)
        if !nockin && so_xa >= 1 && (s_r0 - s_l1) > 20.0
          t0x = s_l1 * ux + kh_xa_d * nx; t0y = y1_in + s_l1 * uy + kh_xa_d * ny
          t1x = s_r0 * ux + kh_xa_d * nx; t1y = y1_in + s_r0 * uy + kh_xa_d * ny
          if huong_xa == 2
            rp = [[t0x, t0y], [t1x, t1y], [t1x + day_van * nx, t1y + day_van * ny], [t0x + day_van * nx, t0y + day_van * ny]]
            add_poly_slab_z(ents, "Xa_Truoc_Vat_Doc", tag_thung, mats[:thung], rp, z_top - rong_xa, rong_xa)
          else
            rp = [[t0x, t0y], [t1x, t1y], [t1x + rong_xa * nx, t1y + rong_xa * ny], [t0x + rong_xa * nx, t0y + rong_xa * ny]]
            add_poly_slab_z(ents, "Xa_Truoc_Vat_Ngang", tag_thung, mats[:thung], rp, z_top - day_van, day_van)
          end
        end

        if so_dot > 0
          span_z = z_top - cao_chan - 2.0 * day_van
          t_sh = xa_d_eff + 2.0
          y_sh = [y_d1 + t_sh * (li / [x2_in, 50.0].max), saupb - day_van - 20.0].min
          x_sh = [x_d2 + t_sh * (li / [y1_in, 50.0].max), rong - day_van - 20.0].min
          poly_d = [[day_van, y_sh], [x_sh, day_van], [rong - day_van, day_van], [rong - day_van, saupb - day_van], [day_van, saupb - day_van]]
          so_dot.times do |i|
            dz = cao_chan + day_van + (span_z / (so_dot + 1.0)) * (i + 1) - day_van / 2.0
            add_poly_slab_z(ents, "Dot_Goc_Vat_#{i+1}", tag_thung, mats[:thung], poly_d, dz, day_van)
          end
        end

        carve_panel_cutouts(g_dy, :z, cao_chan,        day_van, 0.0, rong, 0.0, saupb, holes.select { |h| h["vt"] == "day" }, mats[:khoet_lo])
        carve_panel_cutouts(g_nc, :z, z_top - day_van, day_van, 0.0, rong, 0.0, saupb, holes.select { |h| h["vt"] == "noc" }, mats[:khoet_lo]) if g_nc
        carve_panel_cutouts(g_hs, :y, saupb - day_van, day_van, day_van, rong - day_van, z_hoi_0, z_w1, holes.select { |h| h["vt"] == "hau" }, mats[:khoet_lo])
        carve_panel_cutouts(g_ht, :x, 0.0,             day_van, y1_in, saupb, z_hoi_0, z_w1, holes.select { |h| h["vt"] == "hoi_trai" }, mats[:khoet_lo])
        carve_panel_cutouts(g_hb, :x, rong - day_van,  day_van, day_van, saupb, z_hoi_0, z_w1, holes.select { |h| h["vt"] == "hoi_phai" }, mats[:khoet_lo])
        carve_panel_cutouts(g_hp, :y, 0.0,             day_van, x2_in, rong, z_hoi_0, z_w1, holes.select { |h| h["vt"] == "hoi_truoc" }, mats[:khoet_lo])
        unless holes.empty?
          c2_meta = {
            rong: rong, saupb: saupb, day_van: day_van,
            y0_thung: 0.0, y_back_carc: saupb, y_hau_in: saupb - day_van, has_hau: true,
            z_in0: z_hoi_0, z_in1: z_w1, cao_chan: cao_chan, z_top: z_top,
            day_x0: 0.0, day_x1: rong, day_y0: 0.0, day_y1: saupb,
            noc_x0: 0.0, noc_x1: rong, noc_y0: 0.0, noc_y1: saupb,
            hau_x0: day_van, hau_x1: rong - day_van, hau_z0: z_hoi_0, hau_z1: z_w1,
            hoi_y0: day_van, hoi_y1: saupb, hoi_z0: z_hoi_0, hoi_z1: z_w1
          }
          c2_regs = build_notch_infill_panels(ents, tags, mats, holes, c2_meta)
          unless c2_regs.empty?
            ents.grep(Sketchup::Group).select { |g| g.name.start_with?("Dot_Goc_Vat_") }.each do |gd|
              carve_shelf_for_notches(gd, gd.bounds.min.z.to_mm, day_van, day_van, rong - day_van, day_van, saupb - day_van, c2_regs)
            end
          end
        end
        apply_wall_hanging_hardware(ents, tags, mats, g_hs, cfg, rong, saupb, day_van, z_top, nockin, day_van, day_van, rong - 2.0 * day_van, saupb - day_van, z_hoi_0, hz_wall) if is_wall
        carve_connector_holes(g_ht, 0.0,  day_van, conn_l, mats[:lien_ket]) unless conn_l.empty?
        carve_connector_holes(g_hb, rong, day_van, conn_r, mats[:lien_ket]) unless conn_r.empty?

        theta = Math.atan2(-dy, dx)
        ux_d = dx / diag_len; uy_d = -dy / diag_len
        nx_d = -uy_d; ny_d = ux_d
        w_tot = [diag_len - khe_trai - khe_phai - 2.0 * thu_canh, 100.0].max
        dx_l = 0.0 + (khe_trai + thu_canh) * ux_d + y_canh * nx_d
        dy_l = (saupb - sy) + (khe_trai + thu_canh) * uy_d + y_canh * ny_d
        dx_r = dx_l + w_tot * ux_d
        dy_r = dy_l + w_tot * uy_d

        mk_vd = lambda do |nm, sd, ww, px_w, py_w|
          dg = if is_go
                 add_wood_door(ents, nm, tags, mats, sd, wood_style, 0.0, 0.0, 0.0, ww, h_canh, d_canh_go, ang_deg, hien_bl, hz_vat, cfg)
               elsif is_kinh
                 add_glass_door(ents, nm, tags, mats, sd, p_w, 0.0, 0.0, 0.0, ww, h_canh, ang_deg, cfg, hz_vat)
               end
          if dg
            dg.transformation = Geom::Transformation.translation([px_w.mm, py_w.mm, z_canh.mm]) *
                                Geom::Transformation.rotation([0,0,0], [0,0,1], theta) * dg.transformation
          end
        end
        if so_canh == 3
          wd = [(w_tot - khe_giua) / 2.0, 60.0].max
          mk_vd.call("Canh_Goc_Vat_Trai", :left,  wd, dx_l, dy_l)
          mk_vd.call("Canh_Goc_Vat_Phai", :right, wd, dx_r, dy_r)
        elsif so_canh == 2
          mk_vd.call("Canh_Goc_Vat_Phai", :right, w_tot, dx_r, dy_r)
        else
          mk_vd.call("Canh_Goc_Vat_Trai", :left,  w_tot, dx_l, dy_l)
        end
        if hien_bl && (is_go || is_kinh)
          if so_canh == 1 || so_canh == 3
            bl_tx = s_l1 * ux + 37.0 * nx; bl_ty = y1_in + s_l1 * uy + 37.0 * ny
            hz_vat.each_with_index { |zh, idx| add_angled_hinge_plate(ents, "De_BL_Vat_T#{idx+1}", tags["06_Ban_Le_CNC"], mats[:cup_cnc], bl_tx, bl_ty, z_canh + zh, -ux, -uy) }
          end
          if so_canh == 2 || so_canh == 3
            bl_px = s_r0 * ux + 37.0 * nx; bl_py = y1_in + s_r0 * uy + 37.0 * ny
            hz_vat.each_with_index { |zh, idx| add_angled_hinge_plate(ents, "De_BL_Vat_P#{idx+1}", tags["06_Ban_Le_CNC"], mats[:cup_cnc], bl_px, bl_py, z_canh + zh, ux, uy) }
          end
        end
      end

      if cao_chan > 0.5
        cach_t_g = cfg.key?("m13_chan_cach_tuong") ? [cfg["m13_chan_cach_tuong"].to_f, 0.0].max : 32.0
        ly_b_g   = [[saupb - 52.0 - cach_t_g, 100.0].max, saupb - 52.0].min
        lui_in_g = cfg["m12_chan_lui_truoc"].to_f
        ly_f1    = (lui_in_g > 0.1) ? [lui_in_g, saupb - 110.0].min : 32.0
        ly_r_off = (lui_in_g > 0.1) ? lui_in_g : 40.0
        ly_r_leg = (huong == 1) ? [saupb - sy + ly_r_off, ly_b_g].min : (saupb - sy + ly_r_off)
        lx_l, lx_r = compute_leg_x_positions(cfg, rong)
        leg_list = if huong == 1
                     [
                       ["Chan_1", lx_l, ly_b_g, 0.0], ["Chan_2", lx_r, ly_b_g, 180.0],
                       ["Chan_3", lx_l, ly_f1, 0.0],  ["Chan_4", lx_r, [ly_r_leg, y2_in + 30.0].max, 180.0],
                       ["Chan_5", sx * 0.45 - 20.0, saupb * 0.45 - 26.0, 0.0]
                     ]
                   else
                     [
                       ["Chan_1", lx_l, ly_b_g, 0.0], ["Chan_2", lx_r, ly_b_g, 180.0],
                       ["Chan_3", lx_r, ly_f1, 180.0], ["Chan_4", lx_l, [ly_r_leg, y1_in + 30.0].max, 0.0],
                       ["Chan_5", rong - sx * 0.45 - 66.0, saupb * 0.45 - 26.0, 180.0]
                     ]
                   end
        leg_list.each { |ln, lx, ly, lr| add_plastic_leg(ents, ln, tags["03_Chan_Nhua"], mats[:chan_nhua], lx, ly, cao_chan, lr) }
        carve_leg_holes_on_bottom(g_dy, cao_chan, leg_list, mats[:cup_cnc])
      end
      return
    end

    # === 1. TU GOC L VUONG 90 DO ===
    sx_t = [sx - y0_thung, 100.0].max
    sy_t = [sy - y0_thung, 100.0].max
    z_w1    = z_top - (nockin ? day_van : 0.0)
    hz_body = [z_w1 - z_hoi_0, 50.0].max

    if huong == 1
      y_arm = saupb - sy_t
      poly_l = [[0.0, 0.0], [sx_t, 0.0], [sx_t, y_arm], [rong, y_arm], [rong, saupb], [0.0, saupb]]
      g_dy = add_poly_slab_z(ents, "Day_Goc_L", tag_thung, mats[:thung], poly_l, cao_chan, day_van)
      g_nc = nockin ? add_poly_slab_z(ents, "Noc_Goc_L", tag_thung, mats[:thung], poly_l, z_top - day_van, day_van) : nil
      kh_xa_l = nockin ? 0.0 : [khau_xa, [[sx_t, sy_t].min - day_van - (huong_xa == 1 ? rong_xa : day_van) - 20.0, 0.0].max].min
      g_ht_f = add_front_side_panel_y(ents, "Hoi_Truoc_Trai", tag_thung, mats[:thung], 0.0, sx_t, 0.0, day_van, z_hoi_0, z_w1, :right, (nockin ? 0.0 : kt_h), kt_d)
      g_hp   = add_side_panel(ents, "Hoi_Phai", tag_thung, mats[:thung], rong - day_van, day_van, y_arm, sy_t, z_hoi_0, z_w1, (nockin ? 0.0 : kt_h), kt_d, [])
      g_hs   = add_box(ents, "Hau_Sau",        tag_hau,   mats[:hau],   day_van, saupb - day_van, z_hoi_0, rong - 2.0 * day_van, day_van, hz_body)
      g_hb   = add_box(ents, "Hau_Trai",       tag_hau,   mats[:hau],   0.0, day_van, z_hoi_0, day_van, saupb - day_van, hz_body)

      if !nockin && so_xa >= 1
        y_xa = y_arm + kh_xa_l
        x_xa = sx_t - kh_xa_l
        if huong_xa == 2
          add_box(ents, "Xa_Truoc_L_A", tag_thung, mats[:thung], x_xa - day_van, y_xa, z_top - rong_xa, (rong - day_van) - (x_xa - day_van), day_van, rong_xa)
          add_box(ents, "Xa_Truoc_L_B", tag_thung, mats[:thung], x_xa - day_van, day_van, z_top - rong_xa, day_van, y_xa - day_van, rong_xa)
        else
          add_box(ents, "Xa_Truoc_L_A", tag_thung, mats[:thung], x_xa - rong_xa, y_xa, z_top - day_van, (rong - day_van) - (x_xa - rong_xa), rong_xa, day_van)
          add_box(ents, "Xa_Truoc_L_B", tag_thung, mats[:thung], x_xa - rong_xa, day_van, z_top - day_van, rong_xa, y_xa - day_van, day_van)
        end
      end
      if !nockin && so_xa == 2
        if huong_xa == 2
          add_box(ents, "Xa_Sau_L_A", tag_thung, mats[:thung], day_van, saupb - 2.0 * day_van, z_top - rong_xa, rong - 2.0 * day_van, day_van, rong_xa)
          add_box(ents, "Xa_Sau_L_B", tag_thung, mats[:thung], day_van, day_van, z_top - rong_xa, day_van, saupb - 3.0 * day_van, rong_xa)
        else
          add_box(ents, "Xa_Sau_L_A", tag_thung, mats[:thung], day_van, saupb - day_van - rong_xa, z_top - day_van, rong - 2.0 * day_van, rong_xa, day_van)
          add_box(ents, "Xa_Sau_L_B", tag_thung, mats[:thung], day_van, day_van, z_top - day_van, rong_xa, saupb - 2.0 * day_van - rong_xa, day_van)
        end
      end

      if so_dot > 0
        span_z = z_top - cao_chan - 2.0 * day_van
        poly_d = [[day_van, day_van], [sx_t - 15.0, day_van], [sx_t - 15.0, y_arm + 15.0], [rong - day_van, y_arm + 15.0], [rong - day_van, saupb - day_van], [day_van, saupb - day_van]]
        so_dot.times do |i|
          dz = cao_chan + day_van + (span_z / (so_dot + 1.0)) * (i + 1) - day_van / 2.0
          add_poly_slab_z(ents, "Dot_Goc_L_#{i+1}", tag_thung, mats[:thung], poly_d, dz, day_van)
        end
      end

      carve_panel_cutouts(g_dy,   :z, cao_chan,      day_van, 0.0, rong, 0.0, saupb, holes.select { |h| h["vt"] == "day" }, mats[:khoet_lo])
      carve_panel_cutouts(g_nc,   :z, z_top-day_van, day_van, 0.0, rong, 0.0, saupb, holes.select { |h| h["vt"] == "noc" }, mats[:khoet_lo]) if g_nc
      carve_panel_cutouts(g_hs,   :y, saupb-day_van, day_van, day_van, rong - day_van, z_hoi_0, z_w1, holes.select { |h| h["vt"] == "hau" }, mats[:khoet_lo])
      carve_panel_cutouts(g_hb,   :x, 0.0,           day_van, day_van, saupb, z_hoi_0, z_w1, holes.select { |h| h["vt"] == "hoi_trai" }, mats[:khoet_lo])
      carve_panel_cutouts(g_hp,   :x, rong-day_van,  day_van, y_arm, saupb, z_hoi_0, z_w1, holes.select { |h| h["vt"] == "hoi_phai" }, mats[:khoet_lo])
      carve_panel_cutouts(g_ht_f, :y, 0.0,           day_van, 0.0, sx_t, z_hoi_0, z_w1, holes.select { |h| h["vt"] == "hoi_truoc" }, mats[:khoet_lo])
      unless holes.empty?
        c1_meta = {
          rong: rong, saupb: saupb, day_van: day_van,
          y0_thung: 0.0, y_back_carc: saupb, y_hau_in: saupb - day_van, has_hau: true,
          z_in0: z_hoi_0, z_in1: z_w1, cao_chan: cao_chan, z_top: z_top,
          day_x0: 0.0, day_x1: rong, day_y0: 0.0, day_y1: saupb,
          noc_x0: 0.0, noc_x1: rong, noc_y0: 0.0, noc_y1: saupb,
          hau_x0: day_van, hau_x1: rong - day_van, hau_z0: z_hoi_0, hau_z1: z_w1,
          hoi_y0: day_van, hoi_y1: saupb, hoi_z0: z_hoi_0, hoi_z1: z_w1
        }
        c1_regs = build_notch_infill_panels(ents, tags, mats, holes, c1_meta)
        unless c1_regs.empty?
          ents.grep(Sketchup::Group).select { |g| g.name.start_with?("Dot_Goc_L_") }.each do |gd|
            carve_shelf_for_notches(gd, gd.bounds.min.z.to_mm, day_van, day_van, rong - day_van, day_van, saupb - day_van, c1_regs)
          end
        end
      end
      apply_wall_hanging_hardware(ents, tags, mats, g_hs, cfg, rong, saupb, day_van, z_top, nockin, day_van, day_van, rong - 2.0 * day_van, saupb - day_van, z_hoi_0, hz_body) if is_wall
      carve_connector_holes(g_hb, 0.0,  day_van, conn_l, mats[:lien_ket]) unless conn_l.empty?
      carve_connector_holes(g_hp, rong, day_van, conn_r, mats[:lien_ket]) unless conn_r.empty?

      w_a = [rong - sx - khe_phai - 2.0, 80.0].max
      w_b = [saupb - sy - khe_trai - 2.0, 80.0].max
      hz_l = (h_canh >= 900.0) ? [bl_mep, h_canh / 2.0, h_canh - bl_mep] : [bl_mep, h_canh - bl_mep]
      if is_go
        add_wood_door(ents, "Canh_Goc_L_Phai", tags, mats, :right, wood_style, rong - khe_phai, (saupb - sy) + y_canh, z_canh, w_a, h_canh, d_canh_go, ang_deg, hien_bl, hz_l, cfg)
        db = add_wood_door(ents, "Canh_Goc_L_Trai", tags, mats, :left, wood_style, 0.0, 0.0, 0.0, w_b, h_canh, d_canh_go, ang_deg, hien_bl, hz_l, cfg)
      elsif is_kinh
        add_glass_door(ents, "Canh_Goc_L_Phai", tags, mats, :right, p_w, rong - khe_phai, (saupb - sy) + y_canh, z_canh, w_a, h_canh, ang_deg, cfg, hz_l)
        db = add_glass_door(ents, "Canh_Goc_L_Trai", tags, mats, :left, p_w, 0.0, 0.0, 0.0, w_b, h_canh, ang_deg, cfg, hz_l)
      end
      if db
        db.transformation = Geom::Transformation.translation([(sx - y_canh).mm, khe_trai.mm, z_canh.mm]) *
                            Geom::Transformation.rotation([0,0,0], [0,0,1], 90.degrees) * db.transformation
      end

      if cao_chan > 0.5
        cach_t_l = cfg.key?("m13_chan_cach_tuong") ? [cfg["m13_chan_cach_tuong"].to_f, 0.0].max : 32.0
        ly_b_l   = [[saupb - 52.0 - cach_t_l, y_arm + 60.0].max, saupb - 52.0].min
        lui_in_l = cfg["m12_chan_lui_truoc"].to_f
        ly_f_l   = (lui_in_l > 0.1) ? [lui_in_l, saupb - 110.0].min : 32.0
        ly_arm_l = (lui_in_l > 0.1) ? [y_arm + lui_in_l, ly_b_l - 54.0].min : (y_arm + 40.0)
        lx_l, lx_r = compute_leg_x_positions(cfg, rong)
        leg_list = [
          ["Chan_1", lx_l, ly_b_l, 0.0],     ["Chan_2", lx_r, ly_b_l, 180.0],
          ["Chan_3", lx_l, ly_f_l, 0.0],     ["Chan_4", sx_t - 105.0, ly_f_l, 180.0],
          ["Chan_5", lx_r, ly_arm_l, 180.0]
        ]
        leg_list.each { |ln, lx, ly, lr| add_plastic_leg(ents, ln, tags["03_Chan_Nhua"], mats[:chan_nhua], lx, ly, cao_chan, lr) }
        carve_leg_holes_on_bottom(g_dy, cao_chan, leg_list, mats[:cup_cnc])
        if loai_pc > 0
          pc_l = lui_pc
          add_box(ents, "Phao_Chan_L_A", tags["03_Phao_Chan"], mats[:phao_go], sx_t - pc_l - day_pc, y_arm + pc_l, 0.0, rong - (sx_t - pc_l - day_pc), day_pc, cao_chan)
          add_box(ents, "Phao_Chan_L_B", tags["03_Phao_Chan"], mats[:phao_go], sx_t - pc_l - day_pc, 0.0, 0.0, day_pc, y_arm + pc_l, cao_chan)
        end
      end
    else
      y_arm = saupb - sy_t
      x_arm = rong - sx_t
      poly_l = [[0.0, y_arm], [x_arm, y_arm], [x_arm, 0.0], [rong, 0.0], [rong, saupb], [0.0, saupb]]
      g_dy = add_poly_slab_z(ents, "Day_Goc_L", tag_thung, mats[:thung], poly_l, cao_chan, day_van)
      g_nc = nockin ? add_poly_slab_z(ents, "Noc_Goc_L", tag_thung, mats[:thung], poly_l, z_top - day_van, day_van) : nil
      kh_xa_l = nockin ? 0.0 : [khau_xa, [[sx_t, sy_t].min - day_van - (huong_xa == 1 ? rong_xa : day_van) - 20.0, 0.0].max].min
      g_hp_f = add_front_side_panel_y(ents, "Hoi_Truoc_Phai", tag_thung, mats[:thung], x_arm, rong, 0.0, day_van, z_hoi_0, z_w1, :left, (nockin ? 0.0 : kt_h), kt_d)
      g_ht   = add_side_panel(ents, "Hoi_Trai", tag_thung, mats[:thung], 0.0, day_van, y_arm, sy_t, z_hoi_0, z_w1, (nockin ? 0.0 : kt_h), kt_d, [])
      g_hs   = add_box(ents, "Hau_Sau",        tag_hau,   mats[:hau],   day_van, saupb - day_van, z_hoi_0, rong - 2.0 * day_van, day_van, hz_body)
      g_hb   = add_box(ents, "Hau_Phai",       tag_hau,   mats[:hau],   rong - day_van, day_van, z_hoi_0, day_van, saupb - day_van, hz_body)

      if !nockin && so_xa >= 1
        y_xa = y_arm + kh_xa_l
        x_xa = x_arm + kh_xa_l
        if huong_xa == 2
          add_box(ents, "Xa_Truoc_L_A", tag_thung, mats[:thung], day_van, y_xa, z_top - rong_xa, x_xa + day_van - day_van, day_van, rong_xa)
          add_box(ents, "Xa_Truoc_L_B", tag_thung, mats[:thung], x_xa, day_van, z_top - rong_xa, day_van, y_xa - day_van, rong_xa)
        else
          add_box(ents, "Xa_Truoc_L_A", tag_thung, mats[:thung], day_van, y_xa, z_top - day_van, x_xa + rong_xa - day_van, rong_xa, day_van)
          add_box(ents, "Xa_Truoc_L_B", tag_thung, mats[:thung], x_xa, day_van, z_top - day_van, rong_xa, y_xa - day_van, day_van)
        end
      end
      if !nockin && so_xa == 2
        if huong_xa == 2
          add_box(ents, "Xa_Sau_L_A", tag_thung, mats[:thung], day_van, saupb - 2.0 * day_van, z_top - rong_xa, rong - 2.0 * day_van, day_van, rong_xa)
          add_box(ents, "Xa_Sau_L_B", tag_thung, mats[:thung], rong - 2.0 * day_van, day_van, z_top - rong_xa, day_van, saupb - 3.0 * day_van, rong_xa)
        else
          add_box(ents, "Xa_Sau_L_A", tag_thung, mats[:thung], day_van, saupb - day_van - rong_xa, z_top - day_van, rong - 2.0 * day_van, rong_xa, day_van)
          add_box(ents, "Xa_Sau_L_B", tag_thung, mats[:thung], rong - day_van - rong_xa, day_van, z_top - day_van, rong_xa, saupb - 2.0 * day_van - rong_xa, day_van)
        end
      end

      if so_dot > 0
        span_z = z_top - cao_chan - 2.0 * day_van
        poly_d = [[day_van, y_arm + 15.0], [x_arm + 15.0, y_arm + 15.0], [x_arm + 15.0, day_van], [rong - day_van, day_van], [rong - day_van, saupb - day_van], [day_van, saupb - day_van]]
        so_dot.times do |i|
          dz = cao_chan + day_van + (span_z / (so_dot + 1.0)) * (i + 1) - day_van / 2.0
          add_poly_slab_z(ents, "Dot_Goc_L_#{i+1}", tag_thung, mats[:thung], poly_d, dz, day_van)
        end
      end

      carve_panel_cutouts(g_dy,   :z, cao_chan,      day_van, 0.0, rong, 0.0, saupb, holes.select { |h| h["vt"] == "day" }, mats[:khoet_lo])
      carve_panel_cutouts(g_nc,   :z, z_top-day_van, day_van, 0.0, rong, 0.0, saupb, holes.select { |h| h["vt"] == "noc" }, mats[:khoet_lo]) if g_nc
      carve_panel_cutouts(g_hs,   :y, saupb-day_van, day_van, day_van, rong - day_van, z_hoi_0, z_w1, holes.select { |h| h["vt"] == "hau" }, mats[:khoet_lo])
      carve_panel_cutouts(g_ht,   :x, 0.0,           day_van, y_arm, saupb, z_hoi_0, z_w1, holes.select { |h| h["vt"] == "hoi_trai" }, mats[:khoet_lo])
      carve_panel_cutouts(g_hb,   :x, rong-day_van,  day_van, day_van, saupb, z_hoi_0, z_w1, holes.select { |h| h["vt"] == "hoi_phai" }, mats[:khoet_lo])
      carve_panel_cutouts(g_hp_f, :y, 0.0,           day_van, x_arm, rong, z_hoi_0, z_w1, holes.select { |h| h["vt"] == "hoi_truoc" }, mats[:khoet_lo])
      unless holes.empty?
        c1_meta = {
          rong: rong, saupb: saupb, day_van: day_van,
          y0_thung: 0.0, y_back_carc: saupb, y_hau_in: saupb - day_van, has_hau: true,
          z_in0: z_hoi_0, z_in1: z_w1, cao_chan: cao_chan, z_top: z_top,
          day_x0: 0.0, day_x1: rong, day_y0: 0.0, day_y1: saupb,
          noc_x0: 0.0, noc_x1: rong, noc_y0: 0.0, noc_y1: saupb,
          hau_x0: day_van, hau_x1: rong - day_van, hau_z0: z_hoi_0, hau_z1: z_w1,
          hoi_y0: day_van, hoi_y1: saupb, hoi_z0: z_hoi_0, hoi_z1: z_w1
        }
        c1_regs = build_notch_infill_panels(ents, tags, mats, holes, c1_meta)
        unless c1_regs.empty?
          ents.grep(Sketchup::Group).select { |g| g.name.start_with?("Dot_Goc_L_") }.each do |gd|
            carve_shelf_for_notches(gd, gd.bounds.min.z.to_mm, day_van, day_van, rong - day_van, day_van, saupb - day_van, c1_regs)
          end
        end
      end
      apply_wall_hanging_hardware(ents, tags, mats, g_hs, cfg, rong, saupb, day_van, z_top, nockin, day_van, day_van, rong - 2.0 * day_van, saupb - day_van, z_hoi_0, hz_body) if is_wall
      carve_connector_holes(g_ht, 0.0,  day_van, conn_l, mats[:lien_ket]) unless conn_l.empty?
      carve_connector_holes(g_hb, rong, day_van, conn_r, mats[:lien_ket]) unless conn_r.empty?

      w_a = [rong - sx - khe_trai - 2.0, 80.0].max
      w_b = [saupb - sy - khe_phai - 2.0, 80.0].max
      hz_l = (h_canh >= 900.0) ? [bl_mep, h_canh / 2.0, h_canh - bl_mep] : [bl_mep, h_canh - bl_mep]
      if is_go
        add_wood_door(ents, "Canh_Goc_L_Trai", tags, mats, :left, wood_style, khe_trai, (saupb - sy) + y_canh, z_canh, w_a, h_canh, d_canh_go, ang_deg, hien_bl, hz_l, cfg)
        db = add_wood_door(ents, "Canh_Goc_L_Phai", tags, mats, :right, wood_style, 0.0, 0.0, 0.0, w_b, h_canh, d_canh_go, ang_deg, hien_bl, hz_l, cfg)
      elsif is_kinh
        add_glass_door(ents, "Canh_Goc_L_Trai", tags, mats, :left, p_w, khe_trai, (saupb - sy) + y_canh, z_canh, w_a, h_canh, ang_deg, cfg, hz_l)
        db = add_glass_door(ents, "Canh_Goc_L_Phai", tags, mats, :right, p_w, 0.0, 0.0, 0.0, w_b, h_canh, ang_deg, cfg, hz_l)
      end
      if db
        db.transformation = Geom::Transformation.translation([(rong - sx + y_canh).mm, khe_phai.mm, z_canh.mm]) *
                            Geom::Transformation.rotation([0,0,0], [0,0,1], -90.degrees) * db.transformation
      end

      if cao_chan > 0.5
        cach_t_l = cfg.key?("m13_chan_cach_tuong") ? [cfg["m13_chan_cach_tuong"].to_f, 0.0].max : 32.0
        ly_b_l   = [[saupb - 52.0 - cach_t_l, y_arm + 60.0].max, saupb - 52.0].min
        lui_in_l = cfg["m12_chan_lui_truoc"].to_f
        ly_f_l   = (lui_in_l > 0.1) ? [lui_in_l, saupb - 110.0].min : 32.0
        ly_arm_l = (lui_in_l > 0.1) ? [y_arm + lui_in_l, ly_b_l - 54.0].min : (y_arm + 40.0)
        lx_l, lx_r = compute_leg_x_positions(cfg, rong)
        leg_list = [
          ["Chan_1", lx_l, ly_b_l, 0.0],       ["Chan_2", lx_r, ly_b_l, 180.0],
          ["Chan_3", lx_r, ly_f_l, 180.0], ["Chan_4", x_arm + 20.0, ly_f_l, 0.0],
          ["Chan_5", lx_l, ly_arm_l, 0.0]
        ]
        leg_list.each { |ln, lx, ly, lr| add_plastic_leg(ents, ln, tags["03_Chan_Nhua"], mats[:chan_nhua], lx, ly, cao_chan, lr) }
        carve_leg_holes_on_bottom(g_dy, cao_chan, leg_list, mats[:cup_cnc])
        if loai_pc > 0
          pc_l = lui_pc
          add_box(ents, "Phao_Chan_L_A", tags["03_Phao_Chan"], mats[:phao_go], 0.0, y_arm + pc_l, 0.0, x_arm + pc_l + day_pc, day_pc, cao_chan)
          add_box(ents, "Phao_Chan_L_B", tags["03_Phao_Chan"], mats[:phao_go], x_arm + pc_l, 0.0, 0.0, day_pc, y_arm + pc_l, cao_chan)
        end
      end
    end
  end

  # ---------------- 4e. HE TU THIET BI (LO NUONG / LO VI SONG BOSCH / TU LANH / MAY RUA BAT) ----------------
  def build_appliance_cabinet(ents, tags, mats, cfg, ctx)
    tb_kieu    = cfg["u06_tb_kieu"].to_i
    cao_duoi   = [cfg["u07_tb_cao_duoi"].to_f, 150.0].max
    cao_tb1    = [cfg["u08_tb_cao_1"].to_f, 200.0].max
    cao_tb2    = [cfg["u09_tb_cao_2"].to_f, 0.0].max
    thoang_hau = [[cfg["u10_tb_thoang_hau"].to_f, 0.0].max, 120.0].min

    rong = ctx[:rong]; saupb = ctx[:saupb]; cao = ctx[:cao]
    day_van = ctx[:day_van]; y0_thung = ctx[:y0_thung]; y_canh = ctx[:y_canh]
    sauthung = ctx[:sauthung]; z_top = ctx[:z_top]; cao_chan = ctx[:cao_chan]
    is_go = ctx[:is_go]; is_kinh = ctx[:is_kinh]; d_canh_go = ctx[:d_canh_go]
    wood_style = ctx[:wood_style]; p_w = ctx[:p_w]; ang_deg = ctx[:ang_deg]
    hien_bl = ctx[:hien_bl]; bl_mep = ctx[:bl_mep]
    khe_trai = ctx[:khe_trai]; khe_phai = ctx[:khe_phai]
    khe_giua = ctx[:khe_giua]; khe_duoi = ctx[:khe_duoi]; khe_tren = ctx[:khe_tren]
    pull_mm  = ctx[:pull_mm].to_f
    holes    = ctx[:holes]

    tag_thung = tags["01_Thung_Tu"]
    tag_hau   = tags["02_Hau_Tu"]
    tag_tb    = tags["07_Thiet_Bi_3D"]
    w_in      = rong - 2.0 * day_van
    face_x    = khe_trai
    face_w    = [rong - khe_trai - khe_phai, 120.0].max
    face_d    = [y0_thung - y_canh, 18.0].max
    face_d    = d_canh_go if is_go && face_d > d_canh_go + 2.0

    # Tach cau hinh tay nam & chieu tay DOC LAP cho Khoang Duoi (u22..u24) va Khoang Tren (u25..u27)
    mode_map = { 0 => :open, 1 => :left, 2 => :right, 3 => :double, 4 => :drawer }
    top_map  = { 0 => :open, 1 => :left, 2 => :right, 3 => :double, 4 => :flip_up, 5 => :blum_hf }
    m_bot    = mode_map.fetch(cfg["u22_tb_mo_duoi"].to_i, :drawer)
    m_top    = top_map.fetch(cfg["u25_tb_mo_tren"].to_i, :double)
    tb_tn    = [[cfg["u36_tb_tay_nang"].to_i, 1].max, 6].min
    tb_tl_hf = [[cfg["u38_tb_ty_le_hf"].to_f, 30.0].max, 70.0].min
    tb_g_lat = [[cfg["u39_tb_goc_lat"].to_f, 70.0].max, 110.0].min
    mo_cua_p = cfg["n07_mo_cua"].to_f
    cfg_bot, ws_bot = build_zone_door_cfg(cfg, cfg["u23_tb_tay_duoi"].to_i, cfg["u24_tb_chieu_duoi"].to_i, 1, is_go, is_kinh, wood_style)
    cfg_top, ws_top = build_zone_door_cfg(cfg, cfg["u26_tb_tay_tren"].to_i, cfg["u27_tb_chieu_tren"].to_i, 2, is_go, is_kinh, wood_style)

    ket_cau = cfg["m03_ket_cau"].to_i
    ket_cau = 4 if ket_cau < 1 || ket_cau > 7 || ket_cau == 6 # Hau dong nhat phang & kin

    if tb_kieu == 4
      # 4. Khoang May rua bat am tu
      g_ht = add_box(ents, "Hoi_Trai", tag_thung, mats[:thung], 0.0,            y0_thung, 0.0, day_van, sauthung, z_top)
      g_hp = add_box(ents, "Hoi_Phai", tag_thung, mats[:thung], rong - day_van, y0_thung, 0.0, day_van, sauthung, z_top)
      add_box(ents, "Xa_Truoc_MRB", tag_thung, mats[:thung], day_van, y0_thung, z_top - 60.0, w_in, day_van, 60.0)
      carve_panel_cutouts(g_ht, :x, 0.0,          day_van, y0_thung, saupb, 0.0, z_top, holes.select { |h| h["vt"] == "hoi_trai" }, mats[:khoet_lo])
      carve_panel_cutouts(g_hp, :x, rong-day_van, day_van, y0_thung, saupb, 0.0, z_top, holes.select { |h| h["vt"] == "hoi_phai" }, mats[:khoet_lo])
      add_appliance_mockup(ents, "May_Rua_Bat_3D", tag_tb, mats, day_van + 4.0, y0_thung + 10.0, 20.0, w_in - 8.0, [sauthung - 25.0, 200.0].max, [z_top - 90.0, 500.0].max, :dishwasher)
      if is_go || is_kinh
        add_zone_doors(ents, "Canh_MRB", tags, mats, 0.0, y_canh, y0_thung, cao_chan + khe_duoi, rong, [z_top - cao_chan - khe_tren - khe_duoi, 200.0].max, d_canh_go, is_go, is_kinh, ws_bot, p_w, ang_deg, false, bl_mep, cfg_bot, day_van, false, :left, 0.0)
      end
      return
    end

    if tb_kieu == 3
      # 3. Tu bao Tu lanh (2 hoi kich san + hau khoang tren phang kin)
      h_tl = [[cao_duoi, 1400.0].max, z_top - 220.0].min
      g_ht = add_box(ents, "Hoi_Trai", tag_thung, mats[:thung], 0.0,            y0_thung, 0.0, day_van, sauthung, z_top)
      g_hp = add_box(ents, "Hoi_Phai", tag_thung, mats[:thung], rong - day_van, y0_thung, 0.0, day_van, sauthung, z_top)
      g_dt = add_box(ents, "Day_Khoang_Tren_TL", tag_thung, mats[:thung], day_van, y0_thung, h_tl, w_in, sauthung - day_van, day_van)
      g_nc = add_box(ents, "Noc_Tu", tag_thung, mats[:thung], day_van, y0_thung, z_top - day_van, w_in, sauthung, day_van)
      g_ha = add_box(ents, "Hau_Khoang_Tren", tag_hau, mats[:hau], day_van, saupb - day_van, h_tl + day_van, w_in, day_van, [z_top - h_tl - 2.0 * day_van, 40.0].max)
      carve_panel_cutouts(g_ht, :x, 0.0,          day_van, y0_thung, saupb, 0.0, z_top, holes.select { |h| h["vt"] == "hoi_trai" }, mats[:khoet_lo])
      carve_panel_cutouts(g_hp, :x, rong-day_van, day_van, y0_thung, saupb, 0.0, z_top, holes.select { |h| h["vt"] == "hoi_phai" }, mats[:khoet_lo])
      carve_panel_cutouts(g_nc, :z, z_top-day_van, day_van, day_van, rong - day_van, y0_thung, saupb, holes.select { |h| h["vt"] == "noc" }, mats[:khoet_lo])
      carve_panel_cutouts(g_ha, :y, saupb-day_van, day_van, day_van, rong - day_van, h_tl + day_van, z_top - day_van, holes.select { |h| h["vt"] == "hau" }, mats[:khoet_lo])
      unless holes.empty?
        tl_meta = {
          rong: rong, saupb: saupb, day_van: day_van,
          y0_thung: y0_thung, y_back_carc: saupb, y_hau_in: saupb - day_van, has_hau: true,
          z_in0: h_tl + day_van, z_in1: z_top - day_van, cao_chan: 0.0, z_top: z_top,
          day_x0: day_van, day_x1: rong - day_van, day_y0: y0_thung, day_y1: saupb - day_van,
          noc_x0: day_van, noc_x1: rong - day_van, noc_y0: y0_thung, noc_y1: saupb,
          hau_x0: day_van, hau_x1: rong - day_van, hau_z0: h_tl + day_van, hau_z1: z_top - day_van,
          hoi_y0: y0_thung, hoi_y1: saupb, hoi_z0: 0.0, hoi_z1: z_top
        }
        tl_regs = build_notch_infill_panels(ents, tags, mats, holes, tl_meta)
        carve_shelf_for_notches(g_dt, h_tl, day_van, day_van, rong - day_van, y0_thung, saupb - day_van, tl_regs) unless tl_regs.empty?
      end
      add_appliance_mockup(ents, "Tu_Lanh_3D", tag_tb, mats, day_van + 15.0, y0_thung + 16.0, 0.0, w_in - 30.0, [sauthung - 25.0, 260.0].max, h_tl - 25.0, :fridge, day_van + 15.0, y0_thung - 4.0, w_in - 30.0, 20.0, h_tl - 25.0)
      h_top_door = [z_top - h_tl - khe_tren - 2.0, 120.0].max
      if m_top == :flip_up || m_top == :blum_hf
        add_blum_lift_doors(ents, "Canh_Tren_TL", tags, mats, y_canh, y0_thung, h_tl + 2.0, z_top, rong, day_van, h_top_door, face_w, khe_trai, khe_phai, khe_giua, d_canh_go, is_go, is_kinh, ws_top, p_w, hien_bl, cfg_top, tb_tn, mo_cua_p, tb_g_lat, tb_tl_hf, (m_top == :blum_hf))
      else
        add_zone_doors(ents, "Canh_Tren_TL", tags, mats, 0.0, y_canh, y0_thung, h_tl + 2.0, rong, h_top_door, d_canh_go, is_go, is_kinh, ws_top, p_w, ang_deg, hien_bl, bl_mep, cfg_top, day_van, nil, m_top, pull_mm)
      end
      return
    end

    # 1. Cot 1 Lo nuong | 2. Cot 2 Thiet bi (HAU PHANG KIN DONG NHAT SUOT CHIEU CAO THEO m03_ket_cau!)
    dtrum  = [4, 5, 7].include?(ket_cau)
    sauhoi = [2, 5, 7].include?(ket_cau) ? (sauthung - day_van) : sauthung
    hoi_z0 = cao_chan + (dtrum ? day_van : 0.0)
    hoi_z1 = z_top - (dtrum ? day_van : 0.0)
    day_x  = dtrum ? 0.0 : day_van
    day_lx = dtrum ? rong : w_in
    day_ly = (ket_cau == 7) ? sauthung : sauhoi
    noc_ly = (ket_cau == 7) ? sauthung : sauhoi

    g_ht = add_box(ents, "Hoi_Trai", tag_thung, mats[:thung], 0.0,            y0_thung, hoi_z0, day_van, sauhoi, hoi_z1 - hoi_z0)
    g_hp = add_box(ents, "Hoi_Phai", tag_thung, mats[:thung], rong - day_van, y0_thung, hoi_z0, day_van, sauhoi, hoi_z1 - hoi_z0)
    g_dy = add_box(ents, "Day_Tu",   tag_thung, mats[:thung], day_x,          y0_thung, cao_chan, day_lx, day_ly, day_van)
    g_nc = add_box(ents, "Noc_Tu",   tag_thung, mats[:thung], day_x,          y0_thung, z_top - day_van, day_lx, noc_ly, day_van)

    # 1 TAM HAU PHANG DUY NHAT KIN SUOT TU DAY LEN NOC (tru lo nguoi dung chu dong khoet)
    hx  = [2, 5, 7].include?(ket_cau) ? 0.0 : day_van
    hlx = [2, 5, 7].include?(ket_cau) ? rong : w_in
    hy  = (ket_cau == 3) ? (saupb - 15.0 - day_van) : (saupb - day_van)
    hz  = [2, 5].include?(ket_cau) ? cao_chan : (cao_chan + day_van)
    hlz = if [2, 5].include?(ket_cau)
            z_top - cao_chan
          else
            z_top - cao_chan - 2.0 * day_van
          end
    g_ha = add_box(ents, "Hau_Tu", tag_hau, mats[:hau], hx, hy, hz, hlx, day_van, hlz)

    # Cao do cac khoang (canh duoi mac dinh 300mm -> mat thiet bi phu hoi khong cham nhau, khong chong tam)
    z_bot_top = cao_chan + cao_duoi
    z_tb1_0   = z_bot_top + khe_giua
    z_tb1_1   = z_tb1_0 + cao_tb1
    has_tb2   = (tb_kieu == 2 && cao_tb2 >= 180.0 && (z_tb1_1 + khe_giua + cao_tb2) < (z_top - 120.0))
    z_tb2_0   = z_tb1_1 + khe_giua
    z_tb2_1   = has_tb2 ? (z_tb2_0 + cao_tb2) : z_tb1_1

    d_back_lim = [hy - y0_thung, 160.0].max
    d_vent     = [d_back_lim - thoang_hau, 160.0].max

    # Dot ngang do lo (nam lot long sau y0_thung, khong de len day tu va khong chong than lo!)
    tb_shelves = []
    if (z_tb1_0 - day_van) > (cao_chan + day_van + 5.0)
      tb_shelves << [add_box(ents, "Dot_Day_TB1", tag_thung, mats[:thung], day_van, y0_thung, z_tb1_0 - day_van, w_in, d_vent, day_van), z_tb1_0 - day_van]
    end
    tb_shelves << [add_box(ents, "Dot_Tren_TB1", tag_thung, mats[:thung], day_van, y0_thung, z_tb1_1 - day_van, w_in, d_vent, day_van), z_tb1_1 - day_van]
    tb_shelves << [add_box(ents, "Dot_Tren_TB2", tag_thung, mats[:thung], day_van, y0_thung, z_tb2_1 - day_van, w_in, d_vent, day_van), z_tb2_1 - day_van] if has_tb2

    # Khoet lo 3D
    carve_panel_cutouts(g_dy, :z, cao_chan,      day_van, day_x, day_x + day_lx, y0_thung, y0_thung + day_ly, holes.select { |h| h["vt"] == "day" }, mats[:khoet_lo])
    carve_panel_cutouts(g_nc, :z, z_top-day_van, day_van, day_x, day_x + day_lx, y0_thung, y0_thung + noc_ly, holes.select { |h| h["vt"] == "noc" }, mats[:khoet_lo])
    carve_panel_cutouts(g_ha, :y, hy,            day_van, hx, hx + hlx, hz, hz + hlz, holes.select { |h| h["vt"] == "hau" }, mats[:khoet_lo])
    carve_panel_cutouts(g_ht, :x, 0.0,           day_van, y0_thung, y0_thung + sauhoi, hoi_z0, hoi_z1, holes.select { |h| h["vt"] == "hoi_trai" }, mats[:khoet_lo])
    carve_panel_cutouts(g_hp, :x, rong-day_van,  day_van, y0_thung, y0_thung + sauhoi, hoi_z0, hoi_z1, holes.select { |h| h["vt"] == "hoi_phai" }, mats[:khoet_lo])
    unless holes.empty?
      tb_meta = {
        rong: rong, saupb: saupb, day_van: day_van,
        y0_thung: y0_thung, y_back_carc: y0_thung + sauhoi, y_hau_in: hy, has_hau: !g_ha.nil?,
        z_in0: cao_chan + day_van, z_in1: z_top - day_van, cao_chan: cao_chan, z_top: z_top,
        day_x0: day_x, day_x1: day_x + day_lx, day_y0: y0_thung, day_y1: y0_thung + day_ly,
        noc_x0: day_x, noc_x1: day_x + day_lx, noc_y0: y0_thung, noc_y1: y0_thung + noc_ly,
        hau_x0: hx, hau_x1: hx + hlx, hau_z0: hz, hau_z1: hz + hlz,
        hoi_y0: y0_thung, hoi_y1: y0_thung + sauhoi, hoi_z0: hoi_z0, hoi_z1: hoi_z1
      }
      tb_regs = build_notch_infill_panels(ents, tags, mats, holes, tb_meta)
      ctx[:notch_regs] = tb_regs
      unless tb_regs.empty?
        tb_shelves.each { |gd, zd| carve_shelf_for_notches(gd, zd, day_van, day_van, rong - day_van, y0_thung, y0_thung + d_vent, tb_regs) }
      end
    end

    # Mo phong Lo nuong & Lo vi song 3D chi tiet -- MAT KINH PHU HOI (face_x=khe_trai, face_w=rong-khe_trai-khe_phai, y=y_canh)
    add_appliance_mockup(ents, "Lo_Nuong_3D", tag_tb, mats, day_van + 4.0, y0_thung, z_tb1_0, w_in - 8.0, [d_vent - 20.0, 180.0].max, [cao_tb1 - day_van, 150.0].max, :oven, face_x, y_canh, face_w, face_d, cao_tb1)
    if has_tb2
      add_appliance_mockup(ents, "Lo_Vi_Song_3D", tag_tb, mats, day_van + 4.0, y0_thung, z_tb2_0, w_in - 8.0, [d_vent - 20.0, 180.0].max, [cao_tb2 - day_van, 140.0].max, :microwave, face_x, y_canh, face_w, face_d, cao_tb2)
    end

    # Canh khoang duoi (mac dinh ngan keo 300mm + hop ngan keo 3D!) & Canh khoang tren doc lap
    h_bot_d = [cao_duoi - khe_duoi, 100.0].max
    add_zone_doors(ents, "Canh_Duoi_TB", tags, mats, 0.0, y_canh, y0_thung, cao_chan + khe_duoi, rong, h_bot_d, d_canh_go, is_go, is_kinh, ws_bot, p_w, ang_deg, hien_bl, bl_mep, cfg_bot, day_van, nil, m_bot, pull_mm)
    if m_bot == :drawer && (is_go || is_kinh)
      max_bh = [(z_tb1_0 - day_van) - (cao_chan + day_van) - 35.0, 40.0].max
      bh = [max_bh, 190.0].min
      add_box(ents, "Hop_NK_Duoi_TB", tags["05_Ngan_Keo"], mats[:keo], day_van + 13.0, y0_thung + 10.0 - pull_mm, cao_chan + day_van + 15.0, [w_in - 26.0, 80.0].max, [d_back_lim - 60.0, 150.0].max, bh)
    end

    z_top_d0 = z_tb2_1 + khe_giua
    h_top_d  = [z_top - z_top_d0 - khe_tren, 100.0].max
    if m_top == :flip_up || m_top == :blum_hf
      add_blum_lift_doors(ents, "Canh_Tren_TB", tags, mats, y_canh, y0_thung, z_top_d0, z_top, rong, day_van, h_top_d, face_w, khe_trai, khe_phai, khe_giua, d_canh_go, is_go, is_kinh, ws_top, p_w, hien_bl, cfg_top, tb_tn, mo_cua_p, tb_g_lat, tb_tl_hf, (m_top == :blum_hf))
    else
      add_zone_doors(ents, "Canh_Tren_TB", tags, mats, 0.0, y_canh, y0_thung, z_top_d0, rong, h_top_d, d_canh_go, is_go, is_kinh, ws_top, p_w, ang_deg, hien_bl, bl_mep, cfg_top, day_van, nil, m_top, pull_mm)
    end
  end

  # ---------------- 4f. HE TU RUOU (O CARO X + DOT KINH/GO + GIA TREO LY + DEN LED 2 HOI) ----------------
  def build_wine_cabinet(ents, tags, mats, cfg, ctx)
    r_kieu    = cfg["u11_ruou_kieu"].to_i
    cao_duoi  = (r_kieu == 2) ? 0.0 : [cfg["u12_ruou_cao_duoi"].to_f, 0.0].max
    cao_o     = (r_kieu == 3) ? 0.0 : [cfg["u13_ruou_cao_o"].to_f, 0.0].max
    so_dot_r  = [cfg["u14_ruou_so_dot"].to_i, 0].max
    bat_led   = (cfg["u15_ruou_led"].to_i == 1)
    dot_kinh  = (cfg["u16_ruou_loai_dot"].to_i == 1)

    rong = ctx[:rong]; saupb = ctx[:saupb]; cao = ctx[:cao]
    day_van = ctx[:day_van]; y0_thung = ctx[:y0_thung]; y_canh = ctx[:y_canh]
    sauthung = ctx[:sauthung]; z_top = ctx[:z_top]; cao_chan = ctx[:cao_chan]
    is_go = ctx[:is_go]; is_kinh = ctx[:is_kinh]; d_canh_go = ctx[:d_canh_go]
    wood_style = ctx[:wood_style]; p_w = ctx[:p_w]; ang_deg = ctx[:ang_deg]
    hien_bl = ctx[:hien_bl]; bl_mep = ctx[:bl_mep]
    khe_duoi = ctx[:khe_duoi]; khe_tren = ctx[:khe_tren]
    holes = ctx[:holes]

    tag_thung = tags["01_Thung_Tu"]
    tag_hau   = tags["02_Hau_Tu"]
    tag_tb    = tags["07_Thiet_Bi_3D"]
    w_in      = rong - 2.0 * day_van
    hoi_z0    = cao_chan + day_van
    hoi_z1    = z_top - day_van

    g_ht = add_box(ents, "Hoi_Trai", tag_thung, mats[:thung], 0.0,            y0_thung, hoi_z0, day_van, sauthung, hoi_z1 - hoi_z0)
    g_hp = add_box(ents, "Hoi_Phai", tag_thung, mats[:thung], rong - day_van, y0_thung, hoi_z0, day_van, sauthung, hoi_z1 - hoi_z0)
    g_dy = add_box(ents, "Day_Tu",   tag_thung, mats[:thung], 0.0,            y0_thung, cao_chan, rong, sauthung, day_van)
    g_nc = add_box(ents, "Noc_Tu",   tag_thung, mats[:thung], 0.0,            y0_thung, z_top - day_van, rong, sauthung, day_van)
    g_ha = add_box(ents, "Hau_Tu",   tag_hau,   mats[:hau],   day_van,        saupb - day_van, hoi_z0, w_in, day_van, hoi_z1 - hoi_z0)

    carve_panel_cutouts(g_dy, :z, cao_chan,      day_van, 0.0, rong, y0_thung, saupb, holes.select { |h| h["vt"] == "day" }, mats[:khoet_lo])
    carve_panel_cutouts(g_nc, :z, z_top-day_van, day_van, 0.0, rong, y0_thung, saupb, holes.select { |h| h["vt"] == "noc" }, mats[:khoet_lo])
    carve_panel_cutouts(g_ha, :y, saupb-day_van, day_van, day_van, rong - day_van, hoi_z0, hoi_z1, holes.select { |h| h["vt"] == "hau" }, mats[:khoet_lo])
    carve_panel_cutouts(g_ht, :x, 0.0,           day_van, y0_thung, saupb, hoi_z0, hoi_z1, holes.select { |h| h["vt"] == "hoi_trai" }, mats[:khoet_lo])
    carve_panel_cutouts(g_hp, :x, rong-day_van,  day_van, y0_thung, saupb, hoi_z0, hoi_z1, holes.select { |h| h["vt"] == "hoi_phai" }, mats[:khoet_lo])
    wn_regs = []
    unless holes.empty?
      wn_meta = {
        rong: rong, saupb: saupb, day_van: day_van,
        y0_thung: y0_thung, y_back_carc: saupb, y_hau_in: saupb - day_van, has_hau: true,
        z_in0: hoi_z0, z_in1: hoi_z1, cao_chan: cao_chan, z_top: z_top,
        day_x0: 0.0, day_x1: rong, day_y0: y0_thung, day_y1: saupb,
        noc_x0: 0.0, noc_x1: rong, noc_y0: y0_thung, noc_y1: saupb,
        hau_x0: day_van, hau_x1: rong - day_van, hau_z0: hoi_z0, hau_z1: hoi_z1,
        hoi_y0: y0_thung, hoi_y1: saupb, hoi_z0: hoi_z0, hoi_z1: hoi_z1
      }
      wn_regs = build_notch_infill_panels(ents, tags, mats, holes, wn_meta)
      ctx[:notch_regs] = wn_regs
    end

    # Phan tang: Khoang duoi (canh kin) -> Khu o caro X -> Khoang trung bay tren (dot kinh/go + gia treo ly + LED)
    z_cur = hoi_z0
    has_bot = (cao_duoi >= 180.0 && (cao_chan + cao_duoi) < (z_top - 300.0))
    if has_bot
      z_bot_top = cao_chan + cao_duoi
      gd_b = add_box(ents, "Dot_Ngan_KhoangDuoi", tag_thung, mats[:thung], day_van, y0_thung, z_bot_top, w_in, sauthung - day_van, day_van)
      carve_shelf_for_notches(gd_b, z_bot_top, day_van, day_van, rong - day_van, y0_thung, saupb - day_van, wn_regs) unless wn_regs.empty?
      add_zone_doors(ents, "Canh_Duoi_Ruou", tags, mats, 0.0, y_canh, y0_thung, cao_chan + khe_duoi, rong, [z_bot_top - cao_chan - khe_duoi + day_van * 0.5, 120.0].max, d_canh_go, is_go, is_kinh, wood_style, p_w, ang_deg, hien_bl, bl_mep, cfg, day_van, nil)
      z_cur = z_bot_top + day_van
    end

    # O ruou caro X
    z_disp_0 = z_cur
    if cao_o >= 180.0 && (z_cur + cao_o) < (hoi_z1 - 150.0)
      add_wine_x_rack(ents, "O_Ruou_Caro_X", tag_thung, mats[:canh], day_van, y0_thung + 15.0, z_cur, w_in, [sauthung - day_van - 20.0, 120.0].max, cao_o, day_van)
      gd_x = add_box(ents, "Dot_Tren_CaroX", tag_thung, mats[:thung], day_van, y0_thung, z_cur + cao_o, w_in, sauthung - day_van, day_van)
      carve_shelf_for_notches(gd_x, z_cur + cao_o, day_van, day_van, rong - day_van, y0_thung, saupb - day_van, wn_regs) unless wn_regs.empty?
      z_disp_0 = z_cur + cao_o + day_van
    end

    # Khoang trung bay tren: dot kinh 8mm hoac go 18mm + gia treo ly + LED thanh doc 2 hoi
    span_disp = hoi_z1 - z_disp_0
    if span_disp > 180.0
      dot_d = [sauthung - day_van - 25.0, 120.0].max
      if so_dot_r > 0
        so_dot_r.times do |i|
          dz = z_disp_0 + (span_disp / (so_dot_r + 1.0)) * (i + 1)
          if dot_kinh
            gk = add_box(ents, "Dot_Kinh_Ruou_#{i+1}", tags["04_Canh_Kinh"], mats[:dot_kinh], day_van + 2.0, y0_thung + 22.0, dz - 4.0, w_in - 4.0, dot_d, 8.0)
            carve_shelf_for_notches(gk, dz - 4.0, 8.0, day_van + 2.0, rong - day_van - 2.0, y0_thung + 22.0, y0_thung + 22.0 + dot_d, wn_regs) unless wn_regs.empty?
            tag_glass_bom(gk, "Dot_Kinh_TuRuou", w_in, dot_d, 4.0, w_in - 4.0, dot_d, 8.0, mats[:dot_kinh])
          else
            gg = add_box(ents, "Dot_Go_Ruou_#{i+1}", tag_thung, mats[:thung], day_van, y0_thung + 18.0, dz - day_van / 2.0, w_in, dot_d, day_van)
            carve_shelf_for_notches(gg, dz - day_van / 2.0, day_van, day_van, rong - day_van, y0_thung + 18.0, y0_thung + 18.0 + dot_d, wn_regs) unless wn_regs.empty?
          end
        end
      end

      add_wine_glass_rails(ents, tag_tb, mats[:tb_inox], day_van + 15.0, y0_thung + 15.0, hoi_z1, w_in - 30.0, dot_d)

      if bat_led
        add_box(ents, "Den_LED_Trai", tag_tb, mats[:led_am], day_van,        y0_thung + 28.0, z_disp_0 + 15.0, 6.0, 10.0, span_disp - 30.0)
        add_box(ents, "Den_LED_Phai", tag_tb, mats[:led_am], rong-day_van-6, y0_thung + 28.0, z_disp_0 + 15.0, 6.0, 10.0, span_disp - 30.0)
      end

      # Canh khoang trung bay (phu suot ca khu o X + khu trung bay phia tren)
      z_door_u0 = has_bot ? (z_cur + 2.0) : (cao_chan + khe_duoi)
      h_door_u  = [z_top - z_door_u0 - khe_tren, 150.0].max
      add_zone_doors(ents, "Canh_Tren_Ruou", tags, mats, 0.0, y_canh, y0_thung, z_door_u0, rong, h_door_u, d_canh_go, is_go, is_kinh, wood_style, p_w, ang_deg, hien_bl, bl_mep, cfg, day_van, nil)
    end
  end

  # ---------------- 5. HAM DUNG LAI TOAN BO TU BEP TRONG < 0.05 GIAY ----------------
  def read_params(inst)
    return nil unless inst && inst.valid?
    data = DEFAULTS.dup
    defn = inst.definition
    ATTR_KEYS.each do |k|
      v = nil
      [DICT, "nb_tu_bep_v45", "nb_tu_bep_v44", "nb_tu_bep_v43", "nb_tu_bep_v42", "nb_tu_bep_v41", "nb_tu_bep_v40", "nb_tu_bep_v39", "nb_tu_bep_v38", "nb_tu_bep_v37", "nb_tu_bep_v36", "nb_tu_bep_v35", "nb_tu_bep_v34", "nb_tu_bep_v33", "nb_tu_bep_v32", "nb_tu_bep_v31", "nb_tu_bep_v30", "nb_tu_bep_v29", "nb_tu_bep_v28", "nb_tu_bep_v27", "nb_tu_bep_v26", "nb_tu_bep_v25", "nb_tu_bep_v24"].each do |d_name|
        v = inst.get_attribute(d_name, k)
        v = defn.get_attribute(d_name, k) if v.nil?
        break unless v.nil?
      end
      if v.nil?
        v = inst.get_attribute("dynamic_attributes", k)
        v = defn.get_attribute("dynamic_attributes", k) if v.nil?
        v = (v.to_f * 25.4).round(1) if !v.nil? && %w[lenx leny lenz].include?(k)
      end
      next if v.nil?
      data[k] = STR_KEYS.include?(k) ? v.to_s : v.to_f
    end
    data
  end

  def save_params(inst, cfg)
    defn = inst.definition
    ATTR_KEYS.each do |k|
      next unless cfg.key?(k)
      val = STR_KEYS.include?(k) ? cfg[k].to_s : cfg[k].to_f
      inst.set_attribute(DICT, k, val)
      defn.set_attribute(DICT, k, val)
    end
    defn.set_attribute(DICT, "_nb_v46", 1)
    inst.name = cfg["a01_ten_module"].to_s unless cfg["a01_ten_module"].to_s.strip.empty?
  end

  def rebuild_cabinet(inst, cfg)
    return unless inst && inst.valid?
    @rebuilding = true
    model = Sketchup.active_model
    tags  = ensure_tags(model)
    mats  = ensure_materials(model, cfg)

    inst.make_unique if inst.definition.count_instances > 1
    save_params(inst, cfg)

    defn = inst.definition
    ents = defn.entities
    ents.clear!

    he_tu      = cfg["a02_he_tu"].to_i
    rong       = [cfg["lenx"].to_f, 150.0].max
    saupb      = [cfg["leny"].to_f, 150.0].max
    cao        = [cfg["lenz"].to_f, 200.0].max
    cao_chan   = (he_tu == 2) ? 0.0 : [cfg["m01_cao_chan"].to_f, 0.0].max
    day_van    = [cfg["m02_day_van"].to_f, 9.0].max
    ket_cau    = cfg["m03_ket_cau"].to_i
    ket_cau    = 4 if ket_cau == 6 && he_tu != 1
    so_xa      = cfg["m04_so_xa"].to_i
    so_dot     = [cfg["m05_so_dot"].to_i, 0].max
    rong_xa    = [cfg["m06_rong_xa"].to_f, 20.0].max
    huong_xa   = cfg["m07_huong_xa"].to_i

    loai_canh  = cfg["n01_loai_canh"].to_i
    tay_nam    = cfg["n02_tay_nam"].to_i
    chieu_tay  = cfg["n03_chieu_tay"].to_i
    day_kinh   = [cfg["n05_day_kinh"].to_f, 3.0].max
    kieu_mo    = cfg["n06_kieu_mo"].to_i
    if he_tu == 2
      kieu_mo = 2 if [3, 4, 7, 12].include?(kieu_mo)
    else
      kieu_mo = 2 if [8, 9, 10, 11, 14].include?(kieu_mo)
      kieu_mo = 6 if he_tu == 3 && kieu_mo == 7
    end
    tn_type     = [[cfg["n26_tay_nang"].to_i, 1].max, 6].min
    ty_le_hf    = [[cfg["n28_ty_le_hf"].to_f, 30.0].max, 70.0].min
    goc_lat_deg = [[cfg["n29_goc_lat"].to_f, 70.0].max, 110.0].min
    mo_cua     = cfg["n07_mo_cua"].to_f
    hien_bl    = (cfg["n08_bl_hien"].to_i == 1)
    bl_mep     = cfg["n09_bl_mep"].to_f
    nk_t1      = cfg["n10_nk_t1"].to_f
    nk_t2      = cfg["n11_nk_t2"].to_f
    nk_t3      = cfg["n12_nk_t3"].to_f
    pk_loai    = cfg["n14_pk_loai"].to_i
    pk_dong    = cfg["n15_pk_dong"].to_i

    khau_xa_in = cfg["o01_khau_xa"].to_f
    kh_cao     = cfg["o02_khau_hoi_cao"].to_f
    kh_sau     = cfg["o03_khau_hoi_sau"].to_f
    kn_cao     = cfg["o04_khau_nk_cao"].to_f
    kn_sau     = cfg["o05_khau_nk_sau"].to_f

    khe_tren   = cfg["p01_khe_tren"].to_f
    khe_trai   = cfg["p02_khe_trai"].to_f
    khe_phai   = cfg["p03_khe_phai"].to_f
    khe_duoi   = cfg["p04_khe_duoi"].to_f
    khe_giua   = cfg["p05_khe_giua"].to_f

    loai_pc    = (he_tu == 2) ? 0 : cfg["q01_loai_pchan"].to_i
    lui_pc     = cfg["q02_lui_pchan"].to_f
    day_pc     = [cfg["q03_day_pchan"].to_f, 5.0].max
    cao_pc_in  = cfg["q04_cao_pchan"].to_f

    loai_pt    = (he_tu == 1) ? 0 : cfg["r01_loai_pthoat"].to_i
    cao_pt     = (loai_pt > 0) ? [cfg["r02_cao_pthoat"].to_f, 10.0].max : 0.0
    lui_pt     = cfg["r03_lui_pthoat"].to_f

    ptc_vt     = (loai_canh == 0) ? 0 : cfg["s01_ptc_vi_tri"].to_i
    ptc_rl     = (ptc_vt == 1 || ptc_vt == 3) ? [cfg["s02_ptc_rong_trai"].to_f, 0.0].max : 0.0
    ptc_cl_in  = cfg["s03_ptc_cao_trai"].to_f
    ptc_rr     = (ptc_vt == 2 || ptc_vt == 3) ? [cfg["s04_ptc_rong_phai"].to_f, 0.0].max : 0.0
    ptc_cr_in  = cfg["s05_ptc_cao_phai"].to_f
    is_go_cn   = (loai_canh == 1 || loai_canh == 2)
    is_go_tn   = (loai_canh == 5 || loai_canh == 6 || loai_canh == 7)
    is_go      = (is_go_cn || is_go_tn)
    is_kinh    = (loai_canh == 3 || loai_canh == 4 || loai_canh == 8)
    w_bd       = cfg["w05_bien_dang"].to_s
    w_tay      = cfg["w07_tay_go"].to_s
    is_ll1d_h  = is_go_cn && %w[j_direct u_direct z_direct uj_direct uju_direct].include?(w_tay)
    is_go_cj   = is_go_cn && (w_tay == "alu_c" || w_tay == "alu_j")
    is_go_bev  = (is_go_cn && w_tay == "bevel_k") || (loai_canh == 7)

    d_canh_go  = if is_go_tn
                   20.0
                 elsif is_go_cn && w_bd == "shaker_skd_o"
                   23.0
                 elsif is_ll1d_h
                   21.0
                 else
                   18.0
                 end
    wood_style = if loai_canh == 5
                   :pano
                 elsif is_go_bev
                   :bevel
                 else
                   :flat
                 end

    has_lift   = (loai_canh > 0) && he_tu == 2 && [8, 9, 10, 11, 14].include?(kieu_mo)
    is_hf      = (loai_canh > 0) && he_tu == 2 && [9, 10].include?(kieu_mo)
    is_piston2 = (loai_canh > 0) && he_tu == 2 && (kieu_mo == 14)
    has_l      = (loai_canh > 0) && [1, 2, 5, 6].include?(kieu_mo)
    has_r      = (loai_canh > 0) && [2, 6, 13].include?(kieu_mo)
    has_pk     = [5, 6, 7, 10, 11].include?(kieu_mo)
    nk_cnt     = if loai_canh == 0 || he_tu == 2
                   0
                 elsif kieu_mo == 12
                   1
                 elsif kieu_mo == 4
                   3
                 elsif kieu_mo == 3 || kieu_mo == 7
                   if kieu_mo == 7 && [3, 4, 5, 12, 13].include?(pk_loai)
                     1
                   elsif kieu_mo == 7 && pk_loai == 99
                     chw_nk = respond_to?(:resolve_custom_hw_for_cabinet) ? resolve_custom_hw_for_cabinet(cfg) : nil
                     [[(chw_nk ? chw_nk["tiers"].to_i : 1), 1].max, 3].min
                   elsif kieu_mo == 7 && pk_loai == 2
                     3
                   else
                     2
                   end
                 else
                   0
                 end

    is_ck53    = (loai_canh == 4)
    pro_kinh   = is_ck53 ? [day_kinh - 2.0, 0.0].max : 0.0
    pro_cj     = ((is_ck53 && tay_nam == 3) || (is_go_cn && w_tay == "alu_c")) ? 2.0 : 0.0
    pro_ck     = [pro_kinh, pro_cj].max
    y_canh     = is_ck53 ? pro_ck : pro_cj
    y_mat_canh = is_ck53 ? (y_canh + 2.0 - day_kinh) : y_canh
    y0_thung   = if loai_canh == 0
                   0.0
                 elsif loai_canh == 3
                   22.0   # Khung nhom 20x20mm + khe dem giam chan 2mm
                 elsif loai_canh == 8
                   [[cfg["n24_day_khung_bv"].to_f, 16.0].max, 28.0].min + 2.0
                 elsif is_go
                   y_canh + d_canh_go + 2.0
                 else
                   y_canh + 20.0
                 end
    sauthung  = [saupb - y0_thung, 80.0].max

    z_top     = cao - cao_pt
    dtrum     = (ket_cau >= 4)
    nockin    = (he_tu == 2 || he_tu == 3 || so_xa == 3)
    sauhoi    = [2, 5, 7].include?(ket_cau) ? (sauthung - day_van) : sauthung

    z_canh    = cao_chan + khe_duoi
    h_canh    = [z_top - cao_chan - khe_tren - khe_duoi, 50.0].max
    w_don     = [rong - khe_trai - khe_phai, 50.0].max
    w_doi     = [(rong - khe_trai - khe_phai - khe_giua) / 2.0, 40.0].max
    w_trai    = has_r ? w_doi : w_don
    w_phai    = has_l ? w_doi : w_don

    ang_deg   = 90.0 * (mo_cua / 100.0)
    pull_mm   = 350.0 * (mo_cua / 100.0)

    khe_nk_eff = ((is_go_bev || is_ll1d_h) && nk_cnt >= 2) ? [cfg["o06_khe_nk_vat"].to_f, 0.0].max : khe_giua

    hnk1 = if nk_cnt == 1
             (nk_t1 > 20.0 && nk_t1 < h_canh - 80.0) ? nk_t1 : h_canh
           elsif nk_t1 > 0
             nk_t1
           elsif nk_cnt == 3
             (h_canh - 2.0 * khe_nk_eff) / 3.0
           else
             (h_canh - khe_nk_eff) / 2.0
           end
    nk1_is_partial = (nk_cnt == 1 && !has_pk && hnk1 < h_canh - 80.0)
    hnk2 = if nk_t2 > 0
             nk_t2
           elsif nk_cnt == 3
             (h_canh - 2.0 * khe_nk_eff - hnk1) / 2.0
           else
             h_canh - khe_nk_eff - hnk1
           end
    hnk3 = (nk_t3 > 0) ? nk_t3 : (h_canh - 2.0 * khe_nk_eff - hnk1 - hnk2)
    znk1 = z_canh
    znk2 = z_canh + hnk1 + khe_nk_eff
    znk3 = z_canh + hnk1 + hnk2 + 2.0 * khe_nk_eff

    loai_mod  = cfg["u01_loai_mod"].to_i
    loai_mod  = 1 if loai_mod < 1 || loai_mod > 5
    holes     = parse_cutouts(cfg["k01_khoet_lo"])

    khau_xa_val = is_go ? (khau_xa_in > 0 ? khau_xa_in : ((is_go_bev || (is_go_tn && tay_nam == 2)) ? 30.0 : 0.0)) : 0.0
    kt_h_val    = (is_go && kh_cao > 0 && kh_sau > 0) ? kh_cao : 0.0
    kt_d_val    = (kt_h_val > 0) ? kh_sau : 0.0

    if loai_mod == 2 || loai_mod == 3 || loai_mod == 4 || loai_mod == 5
      p_w_mod = (loai_canh == 4) ? 53.0 : (loai_canh == 8 ? [cfg["n23_rong_khung_bv"].to_f, 20.0].max : 20.0)
      ctx = {
        khau_xa: khau_xa_val, kt_h: kt_h_val, kt_d: kt_d_val,
        rong: rong, saupb: saupb, cao: cao, cao_chan: cao_chan, day_van: day_van,
        y0_thung: y0_thung, y_canh: y_canh, sauthung: sauthung, z_top: z_top,
        z_canh: z_canh, h_canh: h_canh, is_go: is_go, is_kinh: is_kinh,
        d_canh_go: d_canh_go, wood_style: wood_style, p_w: p_w_mod, ang_deg: ang_deg,
        hien_bl: hien_bl, bl_mep: bl_mep, so_dot: so_dot,
        khe_trai: khe_trai, khe_phai: khe_phai, khe_giua: khe_giua,
        khe_duoi: khe_duoi, khe_tren: khe_tren,
        loai_pc: loai_pc, lui_pc: lui_pc, day_pc: day_pc, cao_pc_in: cao_pc_in,
        y_mat_canh: y_mat_canh, mo_cua: mo_cua, pull_mm: pull_mm,
        pk_dong: cfg["n15_pk_dong"].to_i,
        day_kinh: day_kinh, tru_k_p19: [cfg["s08_tru_kinh_phao19"].to_f, 0.0].max,
        holes: holes,
        conn_l: read_conn_cache(inst, "_conn_l"),
        conn_r: read_conn_cache(inst, "_conn_r")
      }
      if loai_mod == 2 || loai_mod == 3
        build_corner_cabinet(ents, tags, mats, cfg, ctx)
      elsif loai_mod == 4
        build_appliance_cabinet(ents, tags, mats, cfg, ctx)
      else
        build_wine_cabinet(ents, tags, mats, cfg, ctx)
      end

      # Giu nguyen chan nhua + phao chan + phao noc + phao thoat canh + op hoi/lung cho Tu Thiet Bi & Tu Ruou
      if loai_mod == 4 || loai_mod == 5
        tb_k_now = (loai_mod == 4) ? cfg["u06_tb_kieu"].to_i : 0
        has_legs_m = (cao_chan > 0.5) && !(loai_mod == 4 && (tb_k_now == 3 || tb_k_now == 4))
        tru_k_p19 = ctx[:tru_k_p19]
        h_pchan   = (cao_pc_in > 0.5) ? cao_pc_in : cao_chan
        pc_nk19   = is_kinh && (loai_pc == 1 || loai_pc == 4)
        day_pc_e  = pc_nk19 ? 19.0 : day_pc
        x_full    = -ptc_rl; rong_full = rong + ptc_rl + ptc_rr
        if has_legs_m
          if loai_pc > 0 && h_pchan > 0.5
            if pc_nk19
              add_glass_molding_19(ents, "Phao_Chan_NhomKinh_19", tags["03_Phao_Chan"], mats[:nhom_phao], mats[:kinh_phao], x_full, y0_thung + lui_pc, 0.0, rong_full, h_pchan, day_kinh, tru_k_p19)
            else
              mat_pc = (loai_pc == 2 ? mats[:phao_nhom] : (loai_pc == 3 ? mats[:phao_pvc] : mats[:phao_go]))
              add_box(ents, "Phao_Chan", tags["03_Phao_Chan"], mat_pc, x_full, y0_thung + lui_pc, 0.0, rong_full, day_pc, h_pchan)
            end
          end
          ly_f, ly_b = compute_leg_y_positions(cfg, y0_thung, saupb, lui_pc, day_pc_e)
          lx_l, lx_r = compute_leg_x_positions(cfg, rong)
          legs_m45 = [["Chan_TT", lx_l, ly_f, 0.0], ["Chan_TP", lx_r, ly_f, 180.0], ["Chan_ST", lx_l, ly_b, 0.0], ["Chan_SP", lx_r, ly_b, 180.0]]
          legs_m45 = filter_legs_for_notches(legs_m45, cao_chan, ly_f + 56.0, ctx[:notch_regs]) if ctx[:notch_regs] && !ctx[:notch_regs].empty?
          legs_m45.each { |ln, lx, ly, lr| add_plastic_leg(ents, ln, tags["03_Chan_Nhua"], mats[:chan_nhua], lx, ly, cao_chan, lr) }
          g_day_m45 = ents.grep(Sketchup::Group).find { |gg| gg.name == "Day_Tu" }
          carve_leg_holes_on_bottom(g_day_m45, cao_chan, legs_m45, mats[:cup_cnc]) if g_day_m45
        end
        if loai_pt > 0
          py_pt = (loai_pt == 1) ? (y0_thung + lui_pt) : y_mat_canh
          if is_kinh
            add_glass_molding_19(ents, "Phao_Noc_NhomKinh_19", tags["08_Phao_Noc_Tu"], mats[:nhom_phao], mats[:kinh_phao], x_full, py_pt, z_top, rong_full, cao_pt, day_kinh, tru_k_p19)
          elsif loai_pt == 3
            add_crown_molding(ents, "Phao_Noc_GiatCap", tags["08_Phao_Noc_Tu"], mats[:phao_go], x_full, y_mat_canh, z_top, rong_full, cao_pt)
          else
            add_box(ents, "Phao_Noc_Tu", tags["08_Phao_Noc_Tu"], mats[:phao_go], x_full, py_pt, z_top, rong_full, d_canh_go, cao_pt)
          end
        end
        if ptc_rl > 0.5
          h_ptc_l = (ptc_cl_in > 0.5) ? ptc_cl_in : h_canh
          is_kinh ? add_glass_molding_19(ents, "Phao_Thoat_Canh_Trai_NK19", tags["08_Phao_Thoat_Canh"], mats[:nhom_phao], mats[:kinh_phao], -ptc_rl, y_mat_canh, z_canh, ptc_rl, h_ptc_l, day_kinh, tru_k_p19) :
                    add_box(ents, "Phao_Thoat_Canh_Trai", tags["08_Phao_Thoat_Canh"], mats[:phao_go], -ptc_rl, y_mat_canh, z_canh, ptc_rl, d_canh_go, h_ptc_l)
        end
        if ptc_rr > 0.5
          h_ptc_r = (ptc_cr_in > 0.5) ? ptc_cr_in : h_canh
          is_kinh ? add_glass_molding_19(ents, "Phao_Thoat_Canh_Phai_NK19", tags["08_Phao_Thoat_Canh"], mats[:nhom_phao], mats[:kinh_phao], rong, y_mat_canh, z_canh, ptc_rr, h_ptc_r, day_kinh, tru_k_p19) :
                    add_box(ents, "Phao_Thoat_Canh_Phai", tags["08_Phao_Thoat_Canh"], mats[:phao_go], rong, y_mat_canh, z_canh, ptc_rr, d_canh_go, h_ptc_r)
        end
        # Op hoi & Op lung tich hop cho Tu Thiet Bi / Tu Ruou
        op_hoi_vt = cfg["t01_op_hoi"].to_i; op_lung_on = (cfg["t02_op_lung"].to_i == 1)
        if op_hoi_vt > 0 || op_lung_on
          op_loai = cfg["t03_op_loai"].to_i; op_dk = [[cfg["t06_op_day_kinh"].to_f, 3.0].max, 19.0].min
          op_vat = [cfg["t07_op_vat_kinh"].to_f, 0.0].max; op_vien = cfg["t08_op_vien_53"].to_f
          tag_op = tags["09_Op_Tu_TichHop"]
          z_op_0   = (cfg["t04_op_phu_chan"].to_i == 1) ? 0.0 : cao_chan
          op_c_in  = cfg["t13_op_cao"].to_f
          h_op     = (op_c_in >= 30.0) ? op_c_in : [cao - z_op_0, 30.0].max
          y_op_0 = (cfg["t05_op_phu_canh"].to_i == 1) ? y_mat_canh : y0_thung
          w_op_s = [saupb - y_op_0, 30.0].max
          mk_op = lambda do |pn, pw, ph|
            case op_loai
            when 1 then add_plain_glass_panel(ents, pn, tag_op, mats[:op_kinh], pw, op_dk, ph, op_vat)
            when 2 then add_frame_glass_panel(ents, pn, tag_op, mats[:op_nhom], mats[:op_kinh], pw, ph, 4, op_vien, op_dk, 18.0)
            when 3 then add_frame_glass_panel(ents, pn, tag_op, mats[:op_nhom], mats[:op_kinh], pw, ph, 3, (op_vien > 0.5 ? op_vien : 5.0), op_dk, 20.0, cfg["n25_tru_kinh_20"].to_f)
            else        [add_box(ents, pn, tag_op, mats[:phao_go], 0.0, 0.0, 0.0, pw, d_canh_go, ph), d_canh_go]
            end
          end
          d_ol = 0.0; d_or = 0.0
          if op_hoi_vt == 1 || op_hoi_vt == 3
            g_ol, d_ol = mk_op.call("Op_Hoi_Trai", w_op_s, h_op)
            g_ol.transformation = Geom::Transformation.translation([(-d_ol).mm, (y_op_0 + w_op_s).mm, z_op_0.mm]) * Geom::Transformation.rotation([0,0,0], [0,0,1], -90.degrees) if g_ol
          end
          if op_hoi_vt == 2 || op_hoi_vt == 3
            g_or, d_or = mk_op.call("Op_Hoi_Phai", w_op_s, h_op)
            g_or.transformation = Geom::Transformation.translation([(rong + d_or).mm, y_op_0.mm, z_op_0.mm]) * Geom::Transformation.rotation([0,0,0], [0,0,1], 90.degrees) if g_or
          end
          if op_lung_on
            g_ob, d_ob = mk_op.call("Op_Lung_Tu", rong + d_ol + d_or, h_op)
            g_ob.transformation = Geom::Transformation.translation([(rong + d_or).mm, (saupb + d_ob).mm, z_op_0.mm]) * Geom::Transformation.rotation([0,0,0], [0,0,1], 180.degrees) if g_ob
          end
        end
      end

      if loai_mod == 4 || loai_mod == 5
        cl_45 = read_conn_cache(inst, "_conn_l")
        cr_45 = read_conn_cache(inst, "_conn_r")
        g_hl_45 = ents.grep(Sketchup::Group).find { |gg| gg.name == "Hoi_Trai" }
        g_hr_45 = ents.grep(Sketchup::Group).find { |gg| gg.name == "Hoi_Phai" }
        carve_connector_holes(g_hl_45, 0.0,  day_van, cl_45, mats[:lien_ket]) if g_hl_45 && !cl_45.empty?
        carve_connector_holes(g_hr_45, rong, day_van, cr_45, mats[:lien_ket]) if g_hr_45 && !cr_45.empty?
      end
      defn.set_attribute("dynamic_attributes", "_lengthunits", "CENTIMETERS")
      defn.set_attribute("dynamic_attributes", "a00_info", "Dung Bang Dieu Khien NB Tu Bep Pro V#{VERSION} (Toolbar / Chuot phai)")
      return
    end

    # ==================== 1. THUNG TU (HE TIEU CHUAN) ====================
    bo_day_treo  = (he_tu == 2) ? cfg["m08_bo_day_treo"].to_i : 0
    huong_xa_day = (cfg["m09_huong_xa_day"].to_i == 1) ? 1 : 2
    cao_xa_day   = [[cfg["m10_cao_xa_day"].to_f, 20.0].max, 300.0].min
    hoi_z0  = cao_chan + ((dtrum && bo_day_treo == 0) ? day_van : 0.0)
    hoi_z1  = z_top - ((dtrum && nockin) ? day_van : 0.0)
    khau_xa = is_go ? (khau_xa_in > 0 ? khau_xa_in : ((is_go_bev || (is_go_tn && tay_nam == 2)) ? 30.0 : 0.0)) : 0.0
    kt_h    = (is_go && kh_cao > 0 && kh_sau > 0) ? kh_cao : 0.0
    kt_d    = (kt_h > 0) ? kh_sau : 0.0

    # Khau hoi ngan keo: lay moc la DAY CANH TREN (znk2 cho khe 1, znk3 cho khe 2).
    # Dinh vet khau len tren day canh tren dung 10mm (nt = day_canh_tren + 10.0),
    # phan chieu cao con lai (kn_cao) huong xuong phia canh duoi (nb = nt - kn_cao).
    nk_notches = []
    if is_go && nk_cnt >= 2 && kn_cao > 0 && kn_sau > 0
      nt1 = [znk2 + 10.0, hoi_z1 - 2.0].min
      nb1 = [nt1 - kn_cao, hoi_z0 + 2.0].max
      nk_notches << [nb1, nt1, kn_sau] if nt1 > nb1 + 0.5
      if nk_cnt == 3
        nt2 = [znk3 + 10.0, hoi_z1 - 2.0].min
        nb2 = [nt2 - kn_cao, hoi_z0 + 2.0].max
        nk_notches << [nb2, nt2, kn_sau] if nt2 > nb2 + 0.5
      end
    end
    g_hoi_l = add_side_panel(ents, "Hoi_Trai", tags["01_Thung_Tu"], mats[:thung], 0.0,            day_van, y0_thung, sauhoi, hoi_z0, hoi_z1, kt_h, kt_d, nk_notches)
    g_hoi_r = add_side_panel(ents, "Hoi_Phai", tags["01_Thung_Tu"], mats[:thung], rong - day_van, day_van, y0_thung, sauhoi, hoi_z0, hoi_z1, kt_h, kt_d, nk_notches)

    day_x  = dtrum ? 0.0 : day_van
    day_lx = dtrum ? rong : (rong - 2.0 * day_van)
    day_ly = (ket_cau == 7) ? sauthung : sauhoi
    noc_ly = (ket_cau == 7) ? sauthung : sauhoi

    hy_std_est = (ket_cau == 3) ? (saupb - 15.0 - day_van) : (saupb - day_van)
    hx_std_est = [2, 5, 7].include?(ket_cau) ? 0.0 : day_van
    hlx_std_est = [2, 5, 7].include?(ket_cau) ? rong : (rong - 2.0 * day_van)
    hz_std_est = [2, 5].include?(ket_cau) ? cao_chan : (cao_chan + ((bo_day_treo == 0 || (bo_day_treo == 2 && huong_xa_day == 1)) ? day_van : 0.0))
    hlz_std_est = [z_top - hz_std_est - ((nockin || (so_xa == 2 && huong_xa == 1 && ![2, 5, 7].include?(ket_cau))) ? day_van : 0.0), 40.0].max
    std_notch_meta = {
      rong: rong, saupb: saupb, day_van: day_van,
      y0_thung: y0_thung, y_back_carc: y0_thung + sauhoi,
      y_hau_in: (ket_cau != 6 ? hy_std_est : (y0_thung + sauhoi)), has_hau: (ket_cau != 6),
      z_in0: (bo_day_treo == 0 ? (cao_chan + day_van) : cao_chan),
      z_in1: (nockin ? (z_top - day_van) : z_top),
      cao_chan: cao_chan, z_top: z_top,
      day_x0: day_x, day_x1: day_x + day_lx, day_y0: y0_thung, day_y1: y0_thung + day_ly,
      noc_x0: (dtrum ? 0.0 : day_van), noc_x1: (dtrum ? rong : rong - day_van), noc_y0: y0_thung, noc_y1: y0_thung + noc_ly,
      hau_x0: hx_std_est, hau_x1: hx_std_est + hlx_std_est, hau_z0: hz_std_est, hau_z1: hz_std_est + hlz_std_est,
      hoi_y0: y0_thung, hoi_y1: y0_thung + sauhoi, hoi_z0: hoi_z0, hoi_z1: hoi_z1
    }
    std_notch_regs = holes.empty? ? [] : infer_notch_regions(holes, std_notch_meta)

    g_day  = nil
    if bo_day_treo == 0
      g_day = add_box(ents, "Day_Tu", tags["01_Thung_Tu"], mats[:thung], day_x, y0_thung, cao_chan, day_lx, day_ly, day_van)
    elsif bo_day_treo == 1 || bo_day_treo == 2
      xd_lx = rong - 2.0 * day_van
      if huong_xa_day == 2
        add_box(ents, "Xa_Day_Truoc_Doc", tags["01_Thung_Tu"], mats[:thung], day_van, y0_thung, cao_chan, xd_lx, day_van, cao_xa_day)
      else
        add_box(ents, "Xa_Day_Truoc_Ngang", tags["01_Thung_Tu"], mats[:thung], day_van, y0_thung, cao_chan, xd_lx, cao_xa_day, day_van)
      end
      if bo_day_treo == 2
        xd_z1 = cao_chan + ((huong_xa_day == 2) ? cao_xa_day : day_van)
        segs_xd = trim_rear_rail_segments(day_van, rong - day_van, cao_chan, xd_z1, day_van, std_notch_regs)
        segs_xd.each_with_index do |(sx0, sx1), s_idx|
          slx = sx1 - sx0
          next if slx <= 10.0
          sfx_s = (segs_xd.size > 1) ? "_#{s_idx + 1}" : ""
          if huong_xa_day == 2
            xs_dy = [2, 5, 7].include?(ket_cau) ? (y0_thung + sauhoi - day_van) : (ket_cau == 3 ? (saupb - 15.0 - 2.0 * day_van) : (saupb - 2.0 * day_van))
            add_box(ents, "Xa_Day_Sau_Doc#{sfx_s}", tags["01_Thung_Tu"], mats[:thung], sx0, xs_dy, cao_chan, slx, day_van, cao_xa_day)
          else
            add_box(ents, "Xa_Day_Sau_Ngang#{sfx_s}", tags["01_Thung_Tu"], mats[:thung], sx0, y0_thung + sauhoi - cao_xa_day, cao_chan, slx, cao_xa_day, day_van)
          end
        end
      end
    end
    g_noc  = nil
    g_hau  = nil

    if nockin || so_xa > 0
      xa_x  = (nockin && dtrum) ? 0.0 : day_van
      xa_lx = (nockin && dtrum) ? rong : (rong - 2.0 * day_van)
      xa_y  = y0_thung + (nockin ? 0.0 : khau_xa)
      if nockin
        g_noc = add_box(ents, "Noc_Tu", tags["01_Thung_Tu"], mats[:thung], xa_x, xa_y, z_top - day_van, xa_lx, noc_ly, day_van)
      elsif huong_xa == 2
        add_box(ents, "Xa_Truoc_Doc", tags["01_Thung_Tu"], mats[:thung], xa_x, xa_y, z_top - rong_xa, xa_lx, day_van, rong_xa)
      else
        add_box(ents, "Xa_Truoc_Ngang", tags["01_Thung_Tu"], mats[:thung], xa_x, xa_y, z_top - day_van, xa_lx, rong_xa, day_van)
      end
    end

    if !nockin && so_xa == 2
      xs_z0 = (huong_xa == 2) ? (z_top - rong_xa) : (z_top - day_van)
      segs_xs = trim_rear_rail_segments(day_van, rong - day_van, xs_z0, z_top, day_van, std_notch_regs)
      segs_xs.each_with_index do |(xs_x0, xs_x1), s_idx|
        xs_lx = xs_x1 - xs_x0
        next if xs_lx <= 10.0
        sfx_s = (segs_xs.size > 1) ? "_#{s_idx + 1}" : ""
        if huong_xa == 2
          xs_y = [2, 5, 7].include?(ket_cau) ? (y0_thung + sauhoi - day_van) : (ket_cau == 3 ? (saupb - 15.0 - 2.0 * day_van) : (saupb - 2.0 * day_van))
          add_box(ents, "Xa_Sau_Doc#{sfx_s}", tags["01_Thung_Tu"], mats[:thung], xs_x0, xs_y, z_top - rong_xa, xs_lx, day_van, rong_xa)
        else
          add_box(ents, "Xa_Sau_Ngang#{sfx_s}", tags["01_Thung_Tu"], mats[:thung], xs_x0, y0_thung + sauhoi - rong_xa, z_top - day_van, xs_lx, rong_xa, day_van)
        end
      end
    end

    if ket_cau == 6
      ht_z = z_top - rong_xa - ((nockin || (so_xa == 2 && huong_xa == 1)) ? day_van : 0.0)
      segs_ht = trim_rear_rail_segments(day_van, rong - day_van, ht_z, ht_z + rong_xa, day_van, std_notch_regs)
      segs_ht.each_with_index do |(hx0, hx1), s_idx|
        next if (hx1 - hx0) <= 10.0
        sfx_s = (segs_ht.size > 1) ? "_#{s_idx + 1}" : ""
        add_box(ents, "Hau_Xa_Tren#{sfx_s}", tags["02_Hau_Tu"], mats[:hau], hx0, saupb - day_van, ht_z, hx1 - hx0, day_van, rong_xa)
      end
      hb_z = cao_chan + day_van
      segs_hb = trim_rear_rail_segments(day_van, rong - day_van, hb_z, hb_z + rong_xa, day_van, std_notch_regs)
      segs_hb.each_with_index do |(hx0, hx1), s_idx|
        next if (hx1 - hx0) <= 10.0
        sfx_s = (segs_hb.size > 1) ? "_#{s_idx + 1}" : ""
        add_box(ents, "Hau_Xa_Duoi#{sfx_s}", tags["02_Hau_Tu"], mats[:hau], hx0, saupb - day_van, hb_z, hx1 - hx0, day_van, rong_xa)
      end
    else
      hx  = [2, 5, 7].include?(ket_cau) ? 0.0 : day_van
      hlx = [2, 5, 7].include?(ket_cau) ? rong : (rong - 2.0 * day_van)
      hy  = (ket_cau == 3) ? (saupb - 15.0 - day_van) : (saupb - day_van)
      has_bot_bar_h = (bo_day_treo == 2 && huong_xa_day == 1 && ![2, 5].include?(ket_cau))
      has_bot_full  = (bo_day_treo == 0)
      bot_sub = [2, 5].include?(ket_cau) ? 0.0 : ((has_bot_full || has_bot_bar_h) ? day_van : 0.0)
      hz  = cao_chan + bot_sub
      hlz = if [2, 5].include?(ket_cau)
              z_top - cao_chan
            elsif ket_cau == 7
              z_top - cao_chan - bot_sub - (nockin ? day_van : 0.0)
            else
              z_top - cao_chan - bot_sub - ((nockin || (so_xa == 2 && huong_xa == 1)) ? day_van : 0.0)
            end
      g_hau = add_box(ents, "Hau_Tu", tags["02_Hau_Tu"], mats[:hau], hx, hy, hz, hlx, day_van, hlz)
    end

    # Khoet lo ky thuat 3D that (Hoi trai / Hoi phai / Hau / Day / Noc)
    if !holes.empty?
      carve_panel_cutouts(g_hoi_l, :x, 0.0,            day_van, y0_thung, y0_thung + sauhoi, hoi_z0, hoi_z1, holes.select { |h| h["vt"] == "hoi_trai" }, mats[:khoet_lo])
      carve_panel_cutouts(g_hoi_r, :x, rong - day_van, day_van, y0_thung, y0_thung + sauhoi, hoi_z0, hoi_z1, holes.select { |h| h["vt"] == "hoi_phai" }, mats[:khoet_lo])
      carve_panel_cutouts(g_day,   :z, cao_chan,       day_van, day_x, day_x + day_lx, y0_thung, y0_thung + day_ly, holes.select { |h| h["vt"] == "day" }, mats[:khoet_lo]) if g_day
      carve_panel_cutouts(g_noc,   :z, z_top - day_van, day_van, (dtrum ? 0.0 : day_van), (dtrum ? rong : rong - day_van), y0_thung, y0_thung + noc_ly, holes.select { |h| h["vt"] == "noc" }, mats[:khoet_lo]) if g_noc
      if g_hau
        carve_panel_cutouts(g_hau, :y, hy, day_van, hx, hx + hlx, hz, hz + hlz, holes.select { |h| h["vt"] == "hau" }, mats[:khoet_lo])
      end
      std_notch_meta[:y_hau_in] = g_hau ? hy : (y0_thung + sauhoi)
      std_notch_meta[:has_hau]  = !g_hau.nil?
      std_notch_meta[:z_in0]    = g_day ? (cao_chan + day_van) : cao_chan
      std_notch_meta[:hau_x0]   = g_hau ? hx : hx_std_est
      std_notch_meta[:hau_x1]   = g_hau ? (hx + hlx) : (hx_std_est + hlx_std_est)
      std_notch_meta[:hau_z0]   = g_hau ? hz : hz_std_est
      std_notch_meta[:hau_z1]   = g_hau ? (hz + hlz) : (hz_std_est + hlz_std_est)
      std_notch_regs = build_notch_infill_panels(ents, tags, mats, holes, std_notch_meta)
    end
    apply_wall_hanging_hardware(ents, tags, mats, g_hau, cfg, rong, saupb, y0_thung, z_top, nockin, day_van, hx, hlx, hy, hz, hlz) if he_tu == 2 && ket_cau != 6 && g_hau
    cl_std = read_conn_cache(inst, "_conn_l")
    cr_std = read_conn_cache(inst, "_conn_r")
    carve_connector_holes(g_hoi_l, 0.0,  day_van, cl_std, mats[:lien_ket]) unless cl_std.empty?
    carve_connector_holes(g_hoi_r, rong, day_van, cr_std, mats[:lien_ket]) unless cr_std.empty?

    # ==================== 2. PHAO CHAN (CHINH CAO + DO GIAT VAO THUNG) & 4/6 CHAN NHUA ====================
    # Phao nhom kinh he 19x19 chi ap dung RIENG cho He Canh kinh khung nhom (is_kinh)!
    tru_k_p19   = [cfg["s08_tru_kinh_phao19"].to_f, 0.0].max
    h_pchan     = (cao_pc_in > 0.5) ? cao_pc_in : cao_chan
    pc_is_nk19  = is_kinh && (loai_pc == 1 || loai_pc == 4)
    day_pc_eff  = pc_is_nk19 ? 19.0 : day_pc
    x_full      = -ptc_rl
    rong_full   = rong + ptc_rl + ptc_rr

    if loai_pc > 0 && h_pchan > 0.5
      if pc_is_nk19
        add_glass_molding_19(ents, "Phao_Chan_NhomKinh_19", tags["03_Phao_Chan"], mats[:nhom_phao], mats[:kinh_phao], x_full, y0_thung + lui_pc, 0.0, rong_full, h_pchan, day_kinh, tru_k_p19)
      else
        mat_pc = if loai_pc == 2
                   mats[:phao_nhom]
                 elsif loai_pc == 3
                   mats[:phao_pvc]
                 else
                   mats[:phao_go]
                 end
        add_box(ents, "Phao_Chan", tags["03_Phao_Chan"], mat_pc, x_full, y0_thung + lui_pc, 0.0, rong_full, day_pc, h_pchan)
      end
    end

    if cao_chan > 0.5
      ly_f, ly_b = compute_leg_y_positions(cfg, y0_thung, saupb, lui_pc, day_pc_eff)
      lx_l, lx_r = compute_leg_x_positions(cfg, rong)
      legs = [
        ["Chan_Truoc_Trai", lx_l, ly_f, 0.0],
        ["Chan_Truoc_Phai", lx_r, ly_f, 180.0],
        ["Chan_Sau_Trai",   lx_l, ly_b, 0.0],
        ["Chan_Sau_Phai",   lx_r, ly_b, 180.0]
      ]
      if rong >= 1000.0
        legs << ["Chan_Giua_Truoc", rong / 2.0 - 52.0, ly_f, 0.0]
        legs << ["Chan_Giua_Sau",   rong / 2.0 - 52.0, ly_b, 0.0]
      end
      legs = filter_legs_for_notches(legs, cao_chan, ly_f + 56.0, std_notch_regs) unless std_notch_regs.empty?
      legs.each { |ln, lx, ly, lr| add_plastic_leg(ents, ln, tags["03_Chan_Nhua"], mats[:chan_nhua], lx, ly, cao_chan, lr) }
      carve_leg_holes_on_bottom(g_day, cao_chan, legs, mats[:cup_cnc]) if g_day
    end

    # ==================== 3. PHAO NOC TU (PHIA TREN - BANG MAT CANH / LUI THUNG) ====================
    if loai_pt > 0
      if is_kinh
        py_pt = (loai_pt == 1) ? (y0_thung + lui_pt) : y_mat_canh
        add_glass_molding_19(ents, "Phao_Noc_NhomKinh_19", tags["08_Phao_Noc_Tu"], mats[:nhom_phao], mats[:kinh_phao], x_full, py_pt, z_top, rong_full, cao_pt, day_kinh, tru_k_p19)
      elsif loai_pt == 3
        add_crown_molding(ents, "Phao_Noc_GiatCap", tags["08_Phao_Noc_Tu"], mats[:phao_go], x_full, y_mat_canh, z_top, rong_full, cao_pt)
      else
        py_pt = (loai_pt == 1) ? (y0_thung + lui_pt) : y_mat_canh
        add_box(ents, "Phao_Noc_Tu", tags["08_Phao_Noc_Tu"], mats[:phao_go], x_full, py_pt, z_top, rong_full, d_canh_go, cao_pt)
      end
    end

    # ==================== 3b. PHAO THOAT CANH (BEN TRAI / BEN PHAI CANH - BANG MAT CANH) ====================
    if ptc_rl > 0.5
      h_ptc_l = (ptc_cl_in > 0.5) ? ptc_cl_in : h_canh
      if is_kinh
        add_glass_molding_19(ents, "Phao_Thoat_Canh_Trai_NK19", tags["08_Phao_Thoat_Canh"], mats[:nhom_phao], mats[:kinh_phao], -ptc_rl, y_mat_canh, z_canh, ptc_rl, h_ptc_l, day_kinh, tru_k_p19)
      else
        add_box(ents, "Phao_Thoat_Canh_Trai", tags["08_Phao_Thoat_Canh"], mats[:phao_go], -ptc_rl, y_mat_canh, z_canh, ptc_rl, d_canh_go, h_ptc_l)
      end
    end
    if ptc_rr > 0.5
      h_ptc_r = (ptc_cr_in > 0.5) ? ptc_cr_in : h_canh
      if is_kinh
        add_glass_molding_19(ents, "Phao_Thoat_Canh_Phai_NK19", tags["08_Phao_Thoat_Canh"], mats[:nhom_phao], mats[:kinh_phao], rong, y_mat_canh, z_canh, ptc_rr, h_ptc_r, day_kinh, tru_k_p19)
      else
        add_box(ents, "Phao_Thoat_Canh_Phai", tags["08_Phao_Thoat_Canh"], mats[:phao_go], rong, y_mat_canh, z_canh, ptc_rr, d_canh_go, h_ptc_r)
      end
    end

    # ==================== 3c. OP HOI & OP LUNG TICH HOP VAO TU (OP KINH / KHUNG NHOM 53 / 20x20 / GO) ====================
    op_hoi_vt   = cfg["t01_op_hoi"].to_i
    op_lung_on  = (cfg["t02_op_lung"].to_i == 1)
    if op_hoi_vt > 0 || op_lung_on
      op_loai     = cfg["t03_op_loai"].to_i
      op_phu_chan = (cfg["t04_op_phu_chan"].to_i == 1)
      op_phu_canh = (cfg["t05_op_phu_canh"].to_i == 1)
      op_dk       = [[cfg["t06_op_day_kinh"].to_f, 3.0].max, 19.0].min
      op_vat      = [cfg["t07_op_vat_kinh"].to_f, 0.0].max
      op_vien     = cfg["t08_op_vien_53"].to_f
      tag_op      = tags["09_Op_Tu_TichHop"]

      z_op_0  = op_phu_chan ? 0.0 : cao_chan
      op_c_in = cfg["t13_op_cao"].to_f
      h_op    = (op_c_in >= 30.0) ? op_c_in : [cao - z_op_0, 30.0].max
      y_op_0  = op_phu_canh ? y_mat_canh : y0_thung
      w_op_s  = [saupb - y_op_0, 30.0].max

      build_op_panel = lambda do |pname, pw, ph|
        case op_loai
        when 1
          add_plain_glass_panel(ents, pname, tag_op, mats[:op_kinh], pw, op_dk, ph, op_vat)
        when 2
          add_frame_glass_panel(ents, pname, tag_op, mats[:op_nhom], mats[:op_kinh], pw, ph, 4, op_vien, op_dk, 18.0)
        when 3
          add_frame_glass_panel(ents, pname, tag_op, mats[:op_nhom], mats[:op_kinh], pw, ph, 3, (op_vien > 0.5 ? op_vien : 5.0), op_dk, 20.0, cfg["n25_tru_kinh_20"].to_f)
        else
          [add_box(ents, pname, tag_op, mats[:phao_go], 0.0, 0.0, 0.0, pw, d_canh_go, ph), d_canh_go]
        end
      end

      d_op_l = 0.0
      d_op_r = 0.0
      if op_hoi_vt == 1 || op_hoi_vt == 3
        g_ol, d_op_l = build_op_panel.call("Op_Hoi_Trai", w_op_s, h_op)
        if g_ol
          g_ol.transformation = Geom::Transformation.translation([(-d_op_l).mm, (y_op_0 + w_op_s).mm, z_op_0.mm]) *
                                Geom::Transformation.rotation([0, 0, 0], [0, 0, 1], -90.degrees)
        end
      end

      if op_hoi_vt == 2 || op_hoi_vt == 3
        g_or, d_op_r = build_op_panel.call("Op_Hoi_Phai", w_op_s, h_op)
        if g_or
          g_or.transformation = Geom::Transformation.translation([(rong + d_op_r).mm, y_op_0.mm, z_op_0.mm]) *
                                Geom::Transformation.rotation([0, 0, 0], [0, 0, 1], 90.degrees)
        end
      end

      if op_lung_on
        x_bk_0 = -d_op_l
        x_bk_1 = rong + d_op_r
        w_op_b = x_bk_1 - x_bk_0
        g_ob, d_op_b = build_op_panel.call("Op_Lung_Tu", w_op_b, h_op)
        if g_ob
          g_ob.transformation = Geom::Transformation.translation([x_bk_1.mm, (saupb + d_op_b).mm, z_op_0.mm]) *
                                Geom::Transformation.rotation([0, 0, 0], [0, 0, 1], 180.degrees)
        end
      end
    end

    # ==================== 4. DOT NGANG ====================
    if nk1_is_partial
      dot_ly_nk = [sauthung - 20.0 - day_van - (ket_cau == 3 ? 15.0 : 0.0), 80.0].max
      z_div_nk  = z_canh + hnk1 + khe_nk_eff * 0.5 - day_van * 0.5
      g_div_nk  = add_box(ents, "Dot_Tren_NK1", tags["01_Thung_Tu"], mats[:thung], day_van, y0_thung + 12.0, z_div_nk, rong - 2.0 * day_van, dot_ly_nk + 8.0, day_van)
      carve_shelf_for_notches(g_div_nk, z_div_nk, day_van, day_van, rong - day_van, y0_thung + 12.0, y0_thung + 20.0 + dot_ly_nk, std_notch_regs) unless std_notch_regs.empty?
      if so_dot > 0
        z_up0   = z_div_nk + day_van
        span_up = z_top - day_van - z_up0
        if span_up > 100.0
          so_dot.times do |i|
            dz = z_up0 + (span_up / (so_dot + 1.0)) * (i + 1) - day_van / 2.0
            g_dt = add_box(ents, "Dot_Ngang_#{i + 1}", tags["01_Thung_Tu"], mats[:thung], day_van, y0_thung + 20.0, dz, rong - 2.0 * day_van, dot_ly_nk, day_van)
            carve_shelf_for_notches(g_dt, dz, day_van, day_van, rong - day_van, y0_thung + 20.0, y0_thung + 20.0 + dot_ly_nk, std_notch_regs) unless std_notch_regs.empty?
          end
        end
      end
    elsif so_dot > 0 && nk_cnt == 0 && !has_pk && !is_piston2
      dot_ly = sauthung - 20.0 - day_van - (ket_cau == 3 ? 15.0 : 0.0)
      span_z = z_top - cao_chan - 2.0 * day_van
      so_dot.times do |i|
        dz = cao_chan + day_van + (span_z / (so_dot + 1.0)) * (i + 1) - day_van / 2.0
        g_dt = add_box(ents, "Dot_Ngang_#{i + 1}", tags["01_Thung_Tu"], mats[:thung], day_van, y0_thung + 20.0, dz, rong - 2.0 * day_van, dot_ly, day_van)
        carve_shelf_for_notches(g_dt, dz, day_van, day_van, rong - day_van, y0_thung + 20.0, y0_thung + 20.0 + dot_ly, std_notch_regs) unless std_notch_regs.empty?
      end
    end

    # ==================== 5. BAN LE & CANH MO ====================
    p_w      = (loai_canh == 4) ? 53.0 : (loai_canh == 8 ? [cfg["n23_rong_khung_bv"].to_f, 20.0].max : 20.0)
    is_cj    = (is_ck53 && (tay_nam == 3 || tay_nam == 4)) || is_go_cj
    cj_h     = (is_ck53 || is_go_cj) ? [[cfg["n16_cao_cj"].to_f, 10.0].max, 120.0].min : 22.0
    h_edge_l = resolve_handle_edge(:left, he_tu, chieu_tay)
    cj_b     = (is_cj && h_edge_l == :bottom) ? cj_h : 0.0
    cj_t     = (is_cj && h_edge_l == :top)    ? cj_h : 0.0
    kc_min   = is_kinh ? (p_w + 30.0) : 50.0
    kc_eff   = [bl_mep, kc_min].max

    bl_cnt = (h_canh < 900.0) ? 2 : (h_canh < 1500.0 ? 3 : 4)
    z1_rel = cj_b + kc_eff
    z2_rel = h_canh - cj_t - kc_eff
    hinge_zs_rel = []
    if z2_rel > z1_rel + 20.0
      bl_cnt.times { |i| hinge_zs_rel << (z1_rel + i * ((z2_rel - z1_rel) / (bl_cnt - 1.0))) }
    else
      hinge_zs_rel << (h_canh / 2.0)
    end

    if has_l
      if is_go
        add_wood_door(ents, "Canh_Trai", tags, mats, :left, wood_style, khe_trai, y_canh, z_canh, w_trai, h_canh, d_canh_go, ang_deg, hien_bl, hinge_zs_rel, cfg)
      elsif is_kinh
        add_glass_door(ents, "Canh_Trai", tags, mats, :left, p_w, khe_trai, y_canh, z_canh, w_trai, h_canh, ang_deg, cfg, hinge_zs_rel)
      end
      if hien_bl
        hinge_zs_rel.each_with_index { |zh, i| add_hinge_plate(ents, "De_BL_Trai_#{i+1}", tags["06_Ban_Le_CNC"], mats[:cup_cnc], day_van, y0_thung + 37.0, z_canh + zh, -1) }
      end
    end

    if has_r
      if is_go
        add_wood_door(ents, "Canh_Phai", tags, mats, :right, wood_style, rong - khe_phai, y_canh, z_canh, w_phai, h_canh, d_canh_go, ang_deg, hien_bl, hinge_zs_rel, cfg)
      elsif is_kinh
        add_glass_door(ents, "Canh_Phai", tags, mats, :right, p_w, rong - khe_phai, y_canh, z_canh, w_phai, h_canh, ang_deg, cfg, hinge_zs_rel)
      end
      if hien_bl
        hinge_zs_rel.each_with_index { |zh, i| add_hinge_plate(ents, "De_BL_Phai_#{i+1}", tags["06_Ban_Le_CNC"], mats[:cup_cnc], rong - day_van, y0_thung + 37.0, z_canh + zh, 1) }
      end
    end

    # ==================== 5b. CANH LAT & TAY NANG BLUM AVENTOS / PISTON 2 TANG (TU TREO) ====================
    if has_lift
      add_blum_lift_doors(ents, "Canh", tags, mats, y_canh, y0_thung, z_canh, z_top, rong, day_van, h_canh, w_don, khe_trai, khe_phai, khe_giua, d_canh_go, is_go, is_kinh, wood_style, p_w, hien_bl, cfg, tn_type, mo_cua, goc_lat_deg, ty_le_hf, is_hf, is_piston2, sauthung, ket_cau, std_notch_regs)
    end

    # ==================== 6. NGAN KEO (RAY BI / RAY AM / RAY HOP + LO CNC — V50.0) ====================
    if nk_cnt >= 1
      custom_hw_nk = respond_to?(:resolve_custom_hw_for_cabinet) ? resolve_custom_hw_for_cabinet(cfg) : nil
      d_spec_v50   = respond_to?(:resolve_drawer_slide_spec) ? resolve_drawer_slide_spec(cfg, sauthung, day_van, custom_hw_nk) : nil
      tiers = [[1, znk1, hnk1]]
      tiers << [2, znk2, hnk2] if nk_cnt >= 2
      tiers << [3, znk3, hnk3] if nk_cnt == 3
      tiers.each do |idx, zt, ht|
        if is_go
          add_wood_door(ents, "Canh_NK#{idx}", tags, mats, :drawer, wood_style, khe_trai, y_canh - pull_mm, zt, w_don, ht, d_canh_go, 0.0, false, [], cfg)
        elsif is_kinh
          add_glass_door(ents, "Canh_NK#{idx}", tags, mats, :drawer, p_w, khe_trai, y_canh - pull_mm, zt, w_don, ht, 0.0, cfg, [])
        end
        if !has_pk
          bh = if nk_cnt == 1 && ht > 360.0
                 [[ht * 0.36, 160.0].max, 220.0].min
               elsif ht > 180.0
                 140.0
               else
                 [ht - 35.0, 45.0].max
               end
          if d_spec_v50 && respond_to?(:add_drawer_box_v50_3d)
            z_ref_nk = (idx == 1) ? (cao_chan + day_van) : (zt + 8.0)
            add_drawer_box_v50_3d(ents, "Hop_NK#{idx}", tags["05_Ngan_Keo"], tags["06_Ban_Le_CNC"], mats, day_van, y0_thung + 1.0, z_ref_nk, rong - 2.0 * day_van, bh, d_spec_v50, pull_mm, hien_bl, y0_thung)
          else
            d_nk = [sauthung - 60.0 - day_van, 120.0].max
            add_drawer_box_3d(ents, "Hop_NK#{idx}", tags["05_Ngan_Keo"], mats[:keo], mats[:pk_inox], day_van + 13.0, y0_thung + 1.0 - pull_mm, zt + 15.0, rong - 2.0 * day_van - 26.0, d_nk, bh, day_van)
          end
        end
      end
    end

    # ==================== 7. PHU KIEN TU SETUP THONG SO & LO DINH VI CNC (V50.2 — BO PHU KIEN 3D) ====================
    if has_pk && pk_loai != 11
      if respond_to?(:add_accessory_v50_3d)
        add_accessory_v50_3d(ents, tags, mats, cfg, rong, sauthung, y0_thung, cao_chan, z_top, day_van, pk_loai, pk_dong, pull_mm, hien_bl)
      end
    end

    # Ghi chu gon trong Component Options (neu nguoi dung lo mo)
    defn.set_attribute("dynamic_attributes", "_lengthunits", "CENTIMETERS")
    defn.set_attribute("dynamic_attributes", "a00_info", "Dung Bang Dieu Khien NB Tu Bep Pro V#{VERSION} (Toolbar / Chuot phai)")
    defn.set_attribute("dynamic_attributes", "_a00_info_label", "a00_info")
    defn.set_attribute("dynamic_attributes", "_a00_info_formlabel", "Bang dieu khien")
    defn.set_attribute("dynamic_attributes", "_a00_info_access", "VIEW")
    defn.set_attribute("dynamic_attributes", "_a00_info_units", "STRING")
  ensure
    @rebuilding = false
  end

  # ---------------- 6. TAO KHOI TU MOI & DONG BO SCALE (S) TU DONG ----------------
  def create_cabinet(offset_x_mm = 0.0)
    model = Sketchup.active_model
    model.start_operation("Tao Tu Bep NB Pro V47.0", true)
    defn = model.definitions.add("Tu_Bep_NB_Pro_V47.0")
    tr   = Geom::Transformation.translation([offset_x_mm.mm, 0, 0])
    inst = model.active_entities.add_instance(defn, tr)
    rebuild_cabinet(inst, DEFAULTS.dup)
    model.commit_operation
    model.selection.clear
    model.selection.add(inst)
    inst
  end

  def is_nb_cabinet?(c)
    return false unless c.is_a?(Sketchup::ComponentInstance) && c.valid?
    defn = c.definition
    defn.get_attribute(DICT, "_nb_v46") == 1 ||
      defn.get_attribute("nb_tu_bep_v45", "_nb_v45") == 1 ||
      defn.get_attribute("nb_tu_bep_v44", "_nb_v44") == 1 ||
      defn.get_attribute("nb_tu_bep_v43", "_nb_v43") == 1 ||
      defn.get_attribute("nb_tu_bep_v42", "_nb_v42") == 1 ||
      defn.get_attribute("nb_tu_bep_v41", "_nb_v41") == 1 ||
      defn.get_attribute("nb_tu_bep_v40", "_nb_v40") == 1 ||
      defn.get_attribute("nb_tu_bep_v39", "_nb_v39") == 1 ||
      defn.get_attribute("nb_tu_bep_v38", "_nb_v38") == 1 ||
      defn.get_attribute("nb_tu_bep_v37", "_nb_v37") == 1 ||
      defn.get_attribute("nb_tu_bep_v36", "_nb_v36") == 1 ||
      defn.get_attribute("nb_tu_bep_v35", "_nb_v35") == 1 ||
      defn.get_attribute("nb_tu_bep_v34", "_nb_v34") == 1 ||
      defn.get_attribute("nb_tu_bep_v33", "_nb_v33") == 1 ||
      defn.get_attribute("nb_tu_bep_v32", "_nb_v32") == 1 ||
      defn.get_attribute("nb_tu_bep_v31", "_nb_v31") == 1 ||
      defn.get_attribute("nb_tu_bep_v30", "_nb_v30") == 1 ||
      defn.get_attribute("nb_tu_bep_v29", "_nb_v29") == 1 ||
      defn.get_attribute("nb_tu_bep_v28", "_nb_v28") == 1 ||
      defn.get_attribute("nb_tu_bep_v27", "_nb_v27") == 1 ||
      defn.get_attribute("nb_tu_bep_v26", "_nb_v26") == 1 ||
      defn.get_attribute("nb_tu_bep_v25", "_nb_v25") == 1 ||
      defn.get_attribute("nb_tu_bep_v24", "_nb_v24") == 1 ||
      defn.get_attribute("dynamic_attributes", "_nb_v23") == 1 ||
      defn.get_attribute("dynamic_attributes", "_nb_v22") == 1 ||
      defn.name.start_with?("Tu_Bep_NB_")
  end

  def selected_cabinet
    sel = Sketchup.active_model.selection
    sel.grep(Sketchup::ComponentInstance).find { |c| is_nb_cabinet?(c) }
  end

  def sync_scale_if_needed(inst, transparent = false)
    return false unless inst && inst.valid? && !@rebuilding
    t  = inst.transformation
    sx = t.xaxis.length
    sy = t.yaxis.length
    sz = t.zaxis.length
    return false if (sx - 1.0).abs < 0.0005 && (sy - 1.0).abs < 0.0005 && (sz - 1.0).abs < 0.0005

    cfg = read_params(inst)
    ptc_vt  = cfg["s01_ptc_vi_tri"].to_i
    w_ptc_l = (ptc_vt == 1 || ptc_vt == 3) ? [cfg["s02_ptc_rong_trai"].to_f, 0.0].max : 0.0
    w_ptc_r = (ptc_vt == 2 || ptc_vt == 3) ? [cfg["s04_ptc_rong_phai"].to_f, 0.0].max : 0.0
    op_vt   = cfg["t01_op_hoi"].to_i
    d_op_t  = (op_vt > 0 || cfg["t02_op_lung"].to_i == 1) ? integrated_cladding_depth(cfg, 18.0) : 0.0
    d_op_l  = (op_vt == 1 || op_vt == 3) ? d_op_t : 0.0
    d_op_r  = (op_vt == 2 || op_vt == 3) ? d_op_t : 0.0
    d_op_b  = (cfg["t02_op_lung"].to_i == 1) ? d_op_t : 0.0
    ex_l    = [w_ptc_l, d_op_l].max
    ex_r    = [w_ptc_r, d_op_r].max
    w_tot_x = cfg["lenx"].to_f + ex_l + ex_r
    d_tot_y = cfg["leny"].to_f + d_op_b
    cfg["lenx"] = [(w_tot_x * sx - ex_l - ex_r).round(1), 150.0].max
    cfg["leny"] = [(d_tot_y * sy - d_op_b).round(1), 150.0].max
    cfg["lenz"] = [(cfg["lenz"].to_f * sz).round(1), 200.0].max

    model = Sketchup.active_model
    model.start_operation("Dong bo Scale Tu Bep NB", true, false, transparent)
    inst.transformation = Geom::Transformation.axes(t.origin, t.xaxis.normalize, t.yaxis.normalize, t.zaxis.normalize)
    rebuild_cabinet(inst, cfg)
    model.commit_operation
    true
  end

  def apply_attrs(inst, payload)
    return unless inst && inst.valid?
    model = Sketchup.active_model
    model.start_operation("Cap nhat Tu Bep NB Pro", true)
    cfg = read_params(inst)
    payload.each do |k, v|
      next unless ATTR_KEYS.include?(k)
      cfg[k] = STR_KEYS.include?(k) ? v.to_s : v.to_f
    end
    t = inst.transformation
    if (t.xaxis.length - 1.0).abs > 0.001 || (t.yaxis.length - 1.0).abs > 0.001 || (t.zaxis.length - 1.0).abs > 0.001
      inst.transformation = Geom::Transformation.axes(t.origin, t.xaxis.normalize, t.yaxis.normalize, t.zaxis.normalize)
    end
    rebuild_cabinet(inst, cfg)
    model.commit_operation
    sync_neighbor_connector_holes(model, true)
    push_selection_to_cutout_studio if @cutout_dialog && @cutout_dialog.visible?
  end

  # ---------------- 6b. TU DONG CAP NHAT ONLINE TU GITHUB (NATIVE SKETCHUP::HTTP) ----------------
  def plugin_dir
    __dir__
  end

  def updater_config
    repo_saved = Sketchup.read_default(PREF_SEC, "github_repo", "").to_s.strip
    repo_eff   = repo_saved.empty? ? DEFAULT_GITHUB_REPO : repo_saved
    {
      "repo"       => repo_eff,
      "branch"     => Sketchup.read_default(PREF_SEC, "github_branch", "main").to_s.strip,
      "token"      => Sketchup.read_default(PREF_SEC, "github_token", "").to_s.strip,
      "auto_check" => Sketchup.read_default(PREF_SEC, "auto_check", true) ? true : false,
      "version"    => VERSION,
      "install_dir"=> plugin_dir,
      "persistent" => plugin_dir.downcase.include?("plugins")
    }
  end

  def save_updater_config(cfg)
    repo   = cfg["repo"].to_s.strip
    branch = cfg["branch"].to_s.strip
    branch = "main" if branch.empty?
    token  = cfg["token"].to_s.strip
    auto_c = cfg["auto_check"] ? true : false
    Sketchup.write_default(PREF_SEC, "github_repo",   repo)
    Sketchup.write_default(PREF_SEC, "github_branch", branch)
    Sketchup.write_default(PREF_SEC, "github_token",  token)
    Sketchup.write_default(PREF_SEC, "auto_check",    auto_c)
  end

  def normalize_raw_base(repo_str, branch_str = "main")
    s = repo_str.to_s.strip
    return nil if s.empty?
    br = branch_str.to_s.strip
    br = "main" if br.empty?

    if s.start_with?("https://raw.githubusercontent.com/")
      s = s.sub(%r{/version\.json(\?.*)?$}i, "").sub(%r{/+$}, "")
      return s
    end

    if s =~ %r{\Ahttps?://github\.com/([^/\s]+)/([^/\s#?]+)}i
      owner = Regexp.last_match(1)
      repo  = Regexp.last_match(2).sub(/\.git\z/i, "")
      if s =~ %r{/tree/([^/\s#?]+)}i
        br = Regexp.last_match(1)
      end
      return "https://raw.githubusercontent.com/#{owner}/#{repo}/#{br}"
    end

    if s =~ %r{\A([^/\s]+)/([^/\s]+)\z}
      owner = Regexp.last_match(1)
      repo  = Regexp.last_match(2).sub(/\.git\z/i, "")
      return "https://raw.githubusercontent.com/#{owner}/#{repo}/#{br}"
    end

    nil
  end

  def compare_versions(v1, v2)
    a = v1.to_s.gsub(/^v/i, "").split(".").map(&:to_i)
    b = v2.to_s.gsub(/^v/i, "").split(".").map(&:to_i)
    len = [a.size, b.size].max
    len.times do |i|
      cmp = (a[i] || 0) <=> (b[i] || 0)
      return cmp unless cmp == 0
    end
    0
  end

  def http_get_text(url, token = "", &block)
    sep = url.include?("?") ? "&" : "?"
    full_url = "#{url}#{sep}t=#{Time.now.to_i}"
    req = Sketchup::Http::Request.new(full_url, Sketchup::Http::GET)
    headers = {
      "Cache-Control" => "no-cache",
      "Pragma"        => "no-cache",
      "User-Agent"    => "NB-TuBep-Pro/#{VERSION}"
    }
    headers["Authorization"] = "token #{token}" unless token.to_s.strip.empty?
    req.headers = headers
    @active_http_reqs ||= []
    @active_http_reqs << req
    req.start do |_request, response|
      @active_http_reqs.delete(req)
      code = response.status_code.to_i
      body = response.body.to_s
      block.call(code, body)
    end
  rescue => e
    block.call(0, "Loi ket noi HTTP: #{e.message}")
  end

  def push_update_state(payload)
    return unless @dialog && @dialog.visible?
    json = JSON.generate(payload)
    @dialog.execute_script("onUpdateState(#{json});")
  end

  def check_github_update(silent = false)
    cfg = updater_config
    base = normalize_raw_base(cfg["repo"], cfg["branch"])
    unless base
      unless silent
        push_update_state({
          "state"   => "need_config",
          "current" => VERSION,
          "message" => "Chua nhap dia chi GitHub Repo (VD: username/nb-tu-bep-pro)."
        })
      end
      return
    end

    push_update_state({ "state" => "checking", "current" => VERSION, "message" => "Dang ket noi GitHub..." }) unless silent

    ver_url = "#{base}/version.json"
    http_get_text(ver_url, cfg["token"]) do |code, body|
      if code != 200
        unless silent
          msg = (code == 404) ? "Khong tim thay version.json (404). Kiem tra ten repo/branch." : "Loi tai version.json (HTTP #{code})."
          push_update_state({ "state" => "error", "current" => VERSION, "message" => msg })
        end
        next
      end

      begin
        info = JSON.parse(body)
      rescue => e
        unless silent
          push_update_state({ "state" => "error", "current" => VERSION, "message" => "File version.json sai dinh dang JSON: #{e.message}" })
        end
        next
      end

      remote_ver = info["version"].to_s.strip
      notes      = info["notes"].to_s.strip
      files      = info["files"]
      if !files.is_a?(Array) || files.empty?
        files = [
          { "remote" => "nb_tu_bep_pro/main.rb",    "local" => "main.rb" },
          { "remote" => "nb_tu_bep_pro/panel.html", "local" => "panel.html" }
        ]
      end

      @pending_update = {
        "version"  => remote_ver,
        "notes"    => notes,
        "files"    => files,
        "raw_base" => base,
        "token"    => cfg["token"]
      }

      cmp = compare_versions(remote_ver, VERSION)
      if cmp > 0
        push_update_state({
          "state"   => "available",
          "current" => VERSION,
          "remote"  => remote_ver,
          "notes"   => notes,
          "count"   => files.size,
          "message" => "Da co ban moi V#{remote_ver} tren GitHub!"
        })
      else
        unless silent
          push_update_state({
            "state"   => "up_to_date",
            "current" => VERSION,
            "remote"  => remote_ver.empty? ? VERSION : remote_ver,
            "notes"   => notes,
            "count"   => files.size,
            "message" => "Ban dang dung phien ban moi nhat (V#{VERSION}). Van co the bam Ep dong bo lai."
          })
        end
      end
    end
  end

  def perform_github_update(force = false)
    unless @pending_update
      cfg  = updater_config
      base = normalize_raw_base(cfg["repo"], cfg["branch"])
      unless base
        push_update_state({ "state" => "need_config", "current" => VERSION, "message" => "Hay nhap GitHub Repo truoc khi cap nhat." })
        return
      end
      check_github_update(false)
      return
    end

    upd      = @pending_update
    files    = upd["files"]
    raw_base = upd["raw_base"]
    token    = upd["token"]
    staged   = {}

    dl_step = lambda do |idx|
      if idx >= files.size
        begin
          target_dir = plugin_dir
          Dir.mkdir(target_dir) unless File.directory?(target_dir)
          bak_dir = File.join(target_dir, "backup")
          Dir.mkdir(bak_dir) unless File.directory?(bak_dir)

          staged.each do |local_rel, content|
            safe_rel = local_rel.to_s.gsub("\\", "/").sub(%r{\A/+}, "")
            raise "Duong dan file khong hop le: #{local_rel}" if safe_rel.include?("..")
            dest = File.join(target_dir, safe_rel)
            parent_d = File.dirname(dest)
            Dir.mkdir(parent_d) unless File.directory?(parent_d)
            if File.exist?(dest)
              File.binwrite(File.join(bak_dir, File.basename(dest) + ".bak"), File.binread(dest))
            end
            File.binwrite(dest, content)
          end

          new_ver = upd["version"].to_s.empty? ? VERSION : upd["version"].to_s
          push_update_state({
            "state"   => "done",
            "current" => new_ver,
            "remote"  => new_ver,
            "message" => "Cap nhat thanh cong V#{new_ver} (#{staged.size} file)! Dang nap lai..."
          })

          # Hot reload main.rb + hardware_drawer_cnc.rb + plan_builder_3d.rb + drawing_2d_nb.rb + auth_sync.rb & lam moi giao dien ngay lap tuc
          UI.start_timer(0.25, false) do
            begin
              %w[main.rb hardware_drawer_cnc.rb plan_builder_3d.rb drawing_2d_nb.rb auth_sync.rb].each do |rb_f|
                p_rb = File.join(target_dir, rb_f)
                load(p_rb) if File.exist?(p_rb)
              end
              if @dialog && @dialog.visible?
                @dialog.close
                @dialog = nil
                UI.start_timer(0.15, false) { NB_TuBep_Pro.show_panel }
              end
              if @cutout_dialog && @cutout_dialog.visible?
                @cutout_dialog.close
                @cutout_dialog = nil
                UI.start_timer(0.25, false) { NB_TuBep_Pro.show_cutout_studio }
              end
              if @extra_dialog && @extra_dialog.visible?
                @extra_dialog.close
                @extra_dialog = nil
                UI.start_timer(0.35, false) { NB_TuBep_Pro.show_extra_studio }
              end
              if @dim_dialog && @dim_dialog.visible?
                @dim_dialog.close
                @dim_dialog = nil
                UI.start_timer(0.45, false) { NB_TuBep_Pro.show_dim_studio }
              end
              if @drawing_dialog && @drawing_dialog.visible?
                @drawing_dialog.close
                @drawing_dialog = nil
                UI.start_timer(0.55, false) { NB_TuBep_Pro.show_drawing_studio }
              end
              if @login_dialog && @login_dialog.visible?
                @login_dialog.close
                @login_dialog = nil
                UI.start_timer(0.65, false) { NB_TuBep_Pro.show_login_dialog }
              end
              UI.messagebox("Da cap nhat thanh cong len phien ban V#{new_ver}!\nKhong can khoi dong lai SketchUp.")
            rescue => e
              UI.messagebox("Da tai file thanh cong nhung loi khi nap lai: #{e.message}\nHay tat va mo lai SketchUp.")
            end
          end
        rescue => e
          push_update_state({ "state" => "error", "current" => VERSION, "message" => "Loi luu file: #{e.message}" })
        end
        next
      end

      item   = files[idx]
      remote = item["remote"].to_s.sub(%r{\A/+}, "")
      local  = item["local"].to_s.sub(%r{\A/+}, "")
      url    = "#{raw_base}/#{remote}"

      push_update_state({
        "state"   => "downloading",
        "current" => VERSION,
        "message" => "Dang tai (#{idx + 1}/#{files.size}): #{local}..."
      })

      http_get_text(url, token) do |code, body|
        if code != 200 || body.empty?
          push_update_state({ "state" => "error", "current" => VERSION, "message" => "Loi tai #{remote} (HTTP #{code}). Da huy cap nhat an toan." })
          next
        end
        if local.end_with?(".rb") && body.lstrip.start_with?("<!DOCTYPE", "<html", "<HTML")
          push_update_state({ "state" => "error", "current" => VERSION, "message" => "File #{remote} tra ve HTML thay vi ma Ruby. Kiem tra lai link repo." })
          next
        end
        if local.end_with?(".html") && !(body =~ /<html/i)
          push_update_state({ "state" => "error", "current" => VERSION, "message" => "File #{remote} khong dung dinh dang HTML." })
          next
        end
        staged[local] = body
        dl_step.call(idx + 1)
      end
    end

    dl_step.call(0)
  end


  # ---------------- 6c. HE VE PHAO ROI & TAM OP ROI (COMPONENT DOC LAP + DONG BO SCALE S) ----------------
  def is_nb_extra?(c)
    return false unless c.is_a?(Sketchup::ComponentInstance) && c.valid?
    defn = c.definition
    defn.get_attribute(DICT_EXTRA, "_nb_extra") == 1 || defn.get_attribute("nb_phao_op_v45", "_nb_extra") == 1 || defn.get_attribute("nb_phao_op_v44", "_nb_extra") == 1 || defn.get_attribute("nb_phao_op_v43", "_nb_extra") == 1 || defn.get_attribute("nb_phao_op_v42", "_nb_extra") == 1 || defn.get_attribute("nb_phao_op_v41", "_nb_extra") == 1 || defn.get_attribute("nb_phao_op_v40", "_nb_extra") == 1 || defn.get_attribute("nb_phao_op_v39", "_nb_extra") == 1 || defn.get_attribute("nb_phao_op_v38", "_nb_extra") == 1 || defn.get_attribute("nb_phao_op_v37", "_nb_extra") == 1 || defn.get_attribute("nb_phao_op_v36", "_nb_extra") == 1 || defn.name.start_with?("NB_Phao_Op_")
  end

  def selected_extra
    sel = Sketchup.active_model.selection
    sel.grep(Sketchup::ComponentInstance).find { |c| is_nb_extra?(c) }
  end

  def read_extra_params(inst)
    return nil unless inst && inst.valid?
    data = EXTRA_DEFAULTS.dup
    defn = inst.definition
    EXTRA_KEYS.each do |k|
      v = nil
      [DICT_EXTRA, "nb_phao_op_v45", "nb_phao_op_v44", "nb_phao_op_v43", "nb_phao_op_v42", "nb_phao_op_v41", "nb_phao_op_v40", "nb_phao_op_v39", "nb_phao_op_v38", "nb_phao_op_v37", "nb_phao_op_v36"].each do |dn|
        v = inst.get_attribute(dn, k)
        v = defn.get_attribute(dn, k) if v.nil?
        break unless v.nil?
      end
      next if v.nil?
      data[k] = EXTRA_STR_KEYS.include?(k) ? v.to_s : v.to_f
    end
    data
  end

  def save_extra_params(inst, cfg)
    defn = inst.definition
    EXTRA_KEYS.each do |k|
      next unless cfg.key?(k)
      val = EXTRA_STR_KEYS.include?(k) ? cfg[k].to_s : cfg[k].to_f
      inst.set_attribute(DICT_EXTRA, k, val)
      defn.set_attribute(DICT_EXTRA, k, val)
    end
    defn.set_attribute(DICT_EXTRA, "_nb_extra", 1)
    inst.name = cfg["e01_ten"].to_s unless cfg["e01_ten"].to_s.strip.empty?
  end

  # Dung tam op go phang co ho tro vat moi 45 do canh trai / phai / 2 canh doc / canh tren
  def add_cladding_wood_slab(parent_ents, name, tag, mat, w, d, h, vat_mode)
    return add_box(parent_ents, name, tag, mat, 0.0, 0.0, 0.0, w, d, h) if vat_mode == 0 || w <= 2.0 * d + 5.0
    grp = parent_ents.add_group
    grp.name = name
    grp.layer = tag
    case vat_mode
    when 1 # Vat moi 45 canh trai (x=0)
      prof = [[0.0, 0.0], [w, 0.0], [w, d], [d, d]]
      l1 = prof.map { |px, py| [px.mm, py.mm, 0.mm] }
      l2 = prof.map { |px, py| [px.mm, py.mm, h.mm] }
      loft_loops(grp.entities, l1, l2, mat, false, false)
    when 2 # Vat moi 45 canh phai (x=w)
      prof = [[0.0, 0.0], [w, 0.0], [w - d, d], [0.0, d]]
      l1 = prof.map { |px, py| [px.mm, py.mm, 0.mm] }
      l2 = prof.map { |px, py| [px.mm, py.mm, h.mm] }
      loft_loops(grp.entities, l1, l2, mat, false, false)
    when 3 # Vat moi 45 ca 2 canh doc (trai + phai)
      prof = [[0.0, 0.0], [w, 0.0], [w - d, d], [d, d]]
      l1 = prof.map { |px, py| [px.mm, py.mm, 0.mm] }
      l2 = prof.map { |px, py| [px.mm, py.mm, h.mm] }
      loft_loops(grp.entities, l1, l2, mat, false, false)
    when 4 # Vat 45 canh tren (z=h)
      nose = [3.0, d - 1.0].min
      bev_z = [h - (d - nose), 5.0].max
      prof = [[0.0, 0.0], [d, 0.0], [d, bev_z], [nose, h], [0.0, h]]
      l1 = prof.map { |py, pz| [0.mm, py.mm, pz.mm] }
      l2 = prof.map { |py, pz| [w.mm, py.mm, pz.mm] }
      loft_loops(grp.entities, l1, l2, mat, false, false)
    else
      add_box(grp.entities, "Tam_Op", tag, mat, 0.0, 0.0, 0.0, w, d, h)
    end
    grp
  end

  def rebuild_extra(inst, cfg)
    return unless inst && inst.valid?
    @rebuilding = true
    model = Sketchup.active_model
    tags  = ensure_tags(model)
    tag   = tags["09_Phao_Op_Roi"]

    inst.make_unique if inst.definition.count_instances > 1
    save_extra_params(inst, cfg)

    ents = inst.definition.entities
    ents.clear!

    loai      = cfg["e02_loai"].to_i
    w         = [cfg["e03_rong"].to_f, 15.0].max
    h         = [cfg["e04_cao"].to_f, 15.0].max
    d_in      = [cfg["e05_day"].to_f, 6.0].max
    huong     = cfg["e06_huong"].to_i
    vat_canh  = cfg["e07_vat_canh"].to_i
    bd        = cfg["e08_bien_dang"].to_s
    horiz_3d  = (cfg["e09_huong_soc"].to_i == 2)
    he_nk     = cfg["e10_he_nk"].to_i
    vien_k    = cfg["e11_vien_kinh"].to_f
    dk        = [cfg["e12_day_kinh"].to_f, 3.0].max
    kieu_k    = cfg["e13_kieu_kinh"].to_i
    alpha_in  = cfg["e14_kinh_alpha"].to_f
    alpha_k   = (kieu_k == 1) ? 1.0 : ([[alpha_in, 15.0].max, 100.0].min / 100.0)

    h_chinh   = normalize_hex(cfg["e15_mau_chinh"], "#D7C3AA")
    h_nhom    = normalize_hex(cfg["e16_mau_nhom"],  "#232528")
    h_kinh    = normalize_hex(cfg["e17_mau_kinh"],  "#EFECE4")
    code_slug = cfg["e18_ma_mau"].to_s.gsub(/[^a-zA-Z0-9]/, "")
    pref_go   = code_slug.empty? ? "NB_OpRoi" : "NB_OpRoi_#{code_slug}"

    mat_go    = ensure_hex_mat(model, pref_go,      h_chinh, 1.0,     "#D7C3AA")
    mat_nhom  = ensure_hex_mat(model, "NB_OpNhom",  h_nhom,  1.0,     "#232528")
    mat_kinh  = ensure_hex_mat(model, "NB_OpKinh",  h_kinh,  alpha_k, "#EFECE4")

    body = ents.add_group
    body.name = "Noi_Dung_Phao_Op"
    body.layer = tag
    bents = body.entities

    case loai
    when 1
      add_glass_molding_19(bents, "Phao_NhomKinh_19_Roi", tag, mat_nhom, mat_kinh, 0.0, 0.0, 0.0, w, h, dk, [cfg["e20_tru_kinh"].to_f, 0.0].max)
    when 2
      add_box(bents, "Phao_Go_Phang_Roi", tag, mat_go, 0.0, 0.0, 0.0, w, d_in, h)
    when 3
      add_crown_molding(bents, "Phao_GiatCap_Roi", tag, mat_go, 0.0, 0.0, 0.0, w, h)
    when 4
      add_cladding_wood_slab(bents, "Tam_Op_Go_Roi", tag, mat_go, w, d_in, h, vat_canh)
    when 5
      d_eff = (bd == "shaker_skd_o") ? [d_in, 23.0].max : d_in
      if WOOD_SHAKER_SPECS.key?(bd) && w > 40.0 && h > 40.0
        rw_nom, rd_nom, rprof_nom = WOOD_SHAKER_SPECS[bd]
        sc = [1.0, (w * 0.42) / rw_nom, (h * 0.42) / rw_nom].min
        rw = rw_nom * sc; rd = [rd_nom, d_eff - 6.0].min
        rprof = rprof_nom.map { |u, ry| [u * sc, ry * (rd / rd_nom)] }
        add_box(bents, "Tam_Nen_Op", tag, mat_go, 0.0, rd, 0.0, w, d_eff - rd, h)
        add_shaker_frame_rails(bents, tag, mat_go, 0.0, w, 0.0, h, rprof, nil)
        ix0 = rw; ix1 = w - rw; iz0 = rw; iz1 = h - rw
        if bd == "3d_3d13" && (ix1 - ix0) > 25.0 && (iz1 - iz0) > 25.0
          add_fluted_slab(bents, "Long_Soc_Op", tag, mat_go, ix0, ix1, iz0, iz1, rd - 3.5, rd, "3d_3d13", horiz_3d, nil)
        elsif bd == "3d_3d18" && (ix1 - ix0) > 60.0 && (iz1 - iz0) > 60.0
          add_luxform_diamond_bars(bents, tag, mat_go, ix0, ix1, iz0, iz1, rd - 3.5, rd)
        elsif bd == "3d_3d19" && (ix1 - ix0) > 40.0 && (iz1 - iz0) > 40.0
          mg = 6.0; bv = [18.0, (ix1 - ix0) * 0.22, (iz1 - iz0) * 0.22].min
          rp = bents.add_group; rp.name = "Huynh_Noi_Op"; rp.layer = tag
          lb = [[(ix0+mg).mm, rd.mm, (iz0+mg).mm], [(ix1-mg).mm, rd.mm, (iz0+mg).mm], [(ix1-mg).mm, rd.mm, (iz1-mg).mm], [(ix0+mg).mm, rd.mm, (iz1-mg).mm]]
          lf = [[(ix0+mg+bv).mm, 1.0.mm, (iz0+mg+bv).mm], [(ix1-mg-bv).mm, 1.0.mm, (iz0+mg+bv).mm], [(ix1-mg-bv).mm, 1.0.mm, (iz1-mg-bv).mm], [(ix0+mg+bv).mm, 1.0.mm, (iz1-mg-bv).mm]]
          loft_loops(rp.entities, lb, lf, mat_go, false, false)
        end
      elsif bd == "3d_3d07" && w > 40.0 && h > 40.0
        rd = 4.0
        add_box(bents, "Tam_Nen_3D07_Op", tag, mat_go, 0.0, rd, 0.0, w, d_eff - rd, h)
        add_diamond_relief(bents, tag, mat_go, 0.0, w, 0.0, h, rd, rd)
      elsif %w[3d_3d01 3d_3d02 3d_3d03 3d_3d04 3d_3d05 3d_3d08].include?(bd) && w > 20.0 && h > 20.0
        add_fluted_slab(bents, "Tam_Op_3D_#{bd}", tag, mat_go, 0.0, w, 0.0, h, 0.0, d_eff, bd, horiz_3d, nil)
      else
        add_cladding_wood_slab(bents, "Tam_Op_Go_Roi", tag, mat_go, w, d_eff, h, vat_canh)
      end
    when 6
      # 6. Tam op khung nhom kinh roi (He 53 tran vien / He 20x20 / Bo vien mo rong)
      _g6, d_eff_orient = add_frame_glass_panel(bents, (he_nk == 4 ? "Op_Khung_Nhom_53_Roi" : "Op_Khung_NhomKinh_Roi"), tag, mat_nhom, mat_kinh, w, h, he_nk, vien_k, dk, d_in, [cfg["e20_tru_kinh"].to_f, 0.0].max)
    when 7
      # 7. Tam op kinh cuong luc / kinh son mau roi (op hoi, op tuong bep, op dao)
      vat_k = [cfg["e19_vat_kinh"].to_f, 0.0].max
      _g7, d_eff_orient = add_plain_glass_panel(bents, "Tam_Op_Kinh_Roi", tag, mat_kinh, w, dk, h, vat_k)
    end

    d_rot = if defined?(d_eff_orient) && d_eff_orient.to_f > 0.1
              d_eff_orient.to_f
            elsif loai == 1
              19.0
            elsif loai == 3
              24.0
            else
              d_in
            end

    if huong == 2
      tr_o = Geom::Transformation.translation([d_rot.mm, 0, 0]) * Geom::Transformation.rotation([0,0,0], [0,0,1], 90.degrees)
      body.transformation = tr_o
    elsif huong == 3
      tr_o = Geom::Transformation.translation([0, 0, d_rot.mm]) * Geom::Transformation.rotation([0,0,0], [1,0,0], -90.degrees)
      body.transformation = tr_o
    end
  ensure
    @rebuilding = false
  end

  def create_extra(overrides = {}, offset_x_mm = nil)
    model = Sketchup.active_model
    cur = selected_cabinet || selected_extra
    off_x = offset_x_mm || (cur ? (cur.bounds.max.x.to_mm + 60.0) : 0.0)
    cfg = EXTRA_DEFAULTS.dup
    overrides.each do |k, v|
      next unless EXTRA_KEYS.include?(k.to_s)
      cfg[k.to_s] = EXTRA_STR_KEYS.include?(k.to_s) ? v.to_s : v.to_f
    end
    model.start_operation("Tao Phao / Tam Op Roi NB", true)
    defn = model.definitions.add("NB_Phao_Op_Roi_V47.0")
    tr   = Geom::Transformation.translation([off_x.mm, 0, 0])
    inst = model.active_entities.add_instance(defn, tr)
    rebuild_extra(inst, cfg)
    model.commit_operation
    model.selection.clear
    model.selection.add(inst)
    inst
  end

  def sync_extra_scale_if_needed(inst)
    return false unless inst && inst.valid? && !@rebuilding
    t  = inst.transformation
    sx = t.xaxis.length; sy = t.yaxis.length; sz = t.zaxis.length
    return false if (sx - 1.0).abs < 0.001 && (sy - 1.0).abs < 0.001 && (sz - 1.0).abs < 0.001

    cfg = read_extra_params(inst)
    huong = cfg["e06_huong"].to_i
    loai_e = cfg["e02_loai"].to_i
    if huong == 2
      if loai_e == 7
        cfg["e12_day_kinh"] = [[(cfg["e12_day_kinh"].to_f * sx).round(1), 3.0].max, 19.0].min
      else
        cfg["e05_day"]  = [(cfg["e05_day"].to_f  * sx).round(1), 6.0].max
      end
      cfg["e03_rong"] = [(cfg["e03_rong"].to_f * sy).round(1), 15.0].max
      cfg["e04_cao"]  = [(cfg["e04_cao"].to_f  * sz).round(1), 15.0].max
    elsif huong == 3
      cfg["e03_rong"] = [(cfg["e03_rong"].to_f * sx).round(1), 15.0].max
      cfg["e04_cao"]  = [(cfg["e04_cao"].to_f  * sy).round(1), 15.0].max
      if loai_e == 7
        cfg["e12_day_kinh"] = [[(cfg["e12_day_kinh"].to_f * sz).round(1), 3.0].max, 19.0].min
      else
        cfg["e05_day"]  = [(cfg["e05_day"].to_f  * sz).round(1), 6.0].max
      end
    else
      cfg["e03_rong"] = [(cfg["e03_rong"].to_f * sx).round(1), 15.0].max
      if loai_e == 7
        cfg["e12_day_kinh"] = [[(cfg["e12_day_kinh"].to_f * sy).round(1), 3.0].max, 19.0].min
      else
        cfg["e05_day"]  = [(cfg["e05_day"].to_f  * sy).round(1), 6.0].max
      end
      cfg["e04_cao"]  = [(cfg["e04_cao"].to_f  * sz).round(1), 15.0].max
    end

    model = Sketchup.active_model
    model.start_operation("Dong bo Scale Phao/Op Roi", true)
    inst.transformation = Geom::Transformation.axes(t.origin, t.xaxis.normalize, t.yaxis.normalize, t.zaxis.normalize)
    rebuild_extra(inst, cfg)
    model.commit_operation
    true
  end

  def apply_extra_attrs(inst, payload)
    return unless inst && inst.valid?
    model = Sketchup.active_model
    model.start_operation("Cap nhat Phao / Tam Op Roi", true)
    cfg = read_extra_params(inst)
    payload.each do |k, v|
      next unless EXTRA_KEYS.include?(k)
      cfg[k] = EXTRA_STR_KEYS.include?(k) ? v.to_s : v.to_f
    end
    t = inst.transformation
    if (t.xaxis.length - 1.0).abs > 0.001 || (t.yaxis.length - 1.0).abs > 0.001 || (t.zaxis.length - 1.0).abs > 0.001
      inst.transformation = Geom::Transformation.axes(t.origin, t.xaxis.normalize, t.yaxis.normalize, t.zaxis.normalize)
    end
    rebuild_extra(inst, cfg)
    model.commit_operation
  end

  # ---------------- 7. BANG DIEU KHIEN HTMLDIALOG & OBSERVERS ----------------
  def show_panel
    if respond_to?(:ensure_feature_access!)
      return unless ensure_feature_access!("cad_draw", "Bảng Điều Khiển Tủ Bếp NB") { show_panel }
    end
    if @dialog && @dialog.visible?
      @dialog.bring_to_front
      push_selection_to_panel
      return
    end

    @dialog = UI::HtmlDialog.new(
      dialog_title: "NB Tu Bep Pro V#{VERSION} - Bang Dieu Khien",
      preferences_key: "NB_TuBep_Pro_V48.0_Panel",
      scrollable: false,
      resizable: true,
      width: 400,
      height: 760,
      min_width: 350,
      min_height: 560,
      left: 70,
      top: 70,
      style: UI::HtmlDialog::STYLE_DIALOG
    )
    @dialog.set_file(File.join(plugin_dir, "panel.html"))

    @dialog.add_action_callback("sync_selected") do |_ctx|
      if (inst = selected_cabinet)
        sync_scale_if_needed(inst)
      end
      push_selection_to_panel
    end

    @dialog.add_action_callback("apply_data") do |_ctx, json_str|
      inst = selected_cabinet
      if inst
        t0 = Time.now
        data = JSON.parse(json_str)
        apply_attrs(inst, data)
        ms = ((Time.now - t0) * 1000).round
        @dialog.execute_script("setStatus('Da cap nhat (#{ms}ms)', true);")
      else
        @dialog.execute_script("setStatus('Chua chon tu NB!', false);")
      end
    end

    @dialog.add_action_callback("spawn_cabinet") do |_ctx|
      cur = selected_cabinet || selected_extra
      off_x = cur ? (cur.bounds.max.x.to_mm + 50.0) : 0.0
      create_cabinet(off_x)
      push_selection_to_panel
    end

    @dialog.add_action_callback("get_update_cfg") do |_ctx|
      json = JSON.generate(updater_config)
      @dialog.execute_script("loadUpdateConfig(#{json});")
    end

    @dialog.add_action_callback("save_and_check_update") do |_ctx, json_str|
      cfg = JSON.parse(json_str)
      save_updater_config(cfg)
      @pending_update = nil
      check_github_update(false)
    end

    @dialog.add_action_callback("run_github_update") do |_ctx, force_flag|
      perform_github_update(force_flag.to_s == "1")
    end

    @dialog.add_action_callback("sync_connectors") do |_ctx|
      n = sync_neighbor_connector_holes(Sketchup.active_model, false)
      @dialog.execute_script("setStatus('Da cap nhat lo lien ket D5.5 (#{n} tu)', true);") if @dialog && @dialog.visible?
    end

    @dialog.add_action_callback("open_cutout_studio") do |_ctx|
      show_cutout_studio
    end

    @dialog.add_action_callback("open_drawing_studio") do |_ctx|
      show_drawing_studio
    end

    @dialog.add_action_callback("open_login") do |_ctx|
      show_login_dialog if respond_to?(:show_login_dialog)
    end

    @dialog.add_action_callback("open_plan_builder") do |_ctx|
      show_plan_builder_studio if respond_to?(:show_plan_builder_studio)
    end

    @dialog.add_action_callback("get_custom_hw_lib") do |_ctx|
      lib = respond_to?(:load_custom_hardware_library) ? load_custom_hardware_library : []
      presets = defined?(CNC_HOLE_PRESETS) ? CNC_HOLE_PRESETS : {}
      payload = { "library" => lib, "presets" => presets }
      @dialog.execute_script("if(typeof loadCustomHwLibrary==='function'){loadCustomHwLibrary(#{JSON.generate(payload)});}")
    end

    @dialog.add_action_callback("save_custom_hw_item") do |_ctx, json_str|
      item = JSON.parse(json_str.to_s) rescue {}
      res = respond_to?(:upsert_custom_hardware_item) ? upsert_custom_hardware_item(item) : { "ok" => false, "message" => "Chua nap module phu kien V50." }
      @dialog.execute_script("if(typeof onCustomHwSaved==='function'){onCustomHwSaved(#{JSON.generate(res)});}")
    end

    @dialog.add_action_callback("delete_custom_hw_item") do |_ctx, item_id|
      res = respond_to?(:delete_custom_hardware_item) ? delete_custom_hardware_item(item_id.to_s) : { "ok" => false }
      @dialog.execute_script("if(typeof onCustomHwDeleted==='function'){onCustomHwDeleted(#{JSON.generate(res)});}")
    end

    @dialog.add_action_callback("get_auth_badge") do |_ctx|
      if respond_to?(:auth_badge_summary)
        @dialog.execute_script("if(typeof onAuthBadgeUpdate==='function'){onAuthBadgeUpdate(#{JSON.generate(auth_badge_summary)});}")
      end
    end

    @dialog.show
    attach_observers
  end

  def push_selection_to_panel
    if @dialog && @dialog.visible?
      if (inst = selected_cabinet)
        json = JSON.generate(read_params(inst))
        @dialog.execute_script("loadData(#{json});")
      else
        @dialog.execute_script("loadData(null);")
      end
    end
    push_selection_to_cutout_studio
    push_selection_to_extra_studio
  end

  # ---------------- 7c. GIAO DIEN RIENG VE TAM OP / HOI / PHAO ROI (BIEU TUONG RIENG) ----------------
  def push_selection_to_extra_studio
    return unless @extra_dialog && @extra_dialog.visible?
    if (ext = selected_extra)
      json = JSON.generate(read_extra_params(ext))
      @extra_dialog.execute_script("loadExtraData(#{json});")
    else
      @extra_dialog.execute_script("loadExtraData(null);")
    end
  end

  def show_extra_studio
    if respond_to?(:ensure_feature_access!)
      return unless ensure_feature_access!("quote_module", "Vẽ Tấm Ốp / Hồi / Phào Rời NB") { show_extra_studio }
    end
    if @extra_dialog && @extra_dialog.visible?
      @extra_dialog.bring_to_front
      push_selection_to_extra_studio
      return
    end

    html_path = File.join(plugin_dir, "extra_studio.html")
    unless File.exist?(html_path)
      UI.messagebox("Chua tim thay file extra_studio.html trong #{plugin_dir}!\nHay cap nhat day du goi V#{VERSION}.")
      return
    end

    @extra_dialog = UI::HtmlDialog.new(
      dialog_title: "NB Ve Tam Op / Hoi / Phao Roi (V#{VERSION})",
      preferences_key: "NB_TuBep_Pro_V48.0_ExtraStudio",
      scrollable: false,
      resizable: true,
      width: 410,
      height: 760,
      min_width: 360,
      min_height: 540,
      left: 500,
      top: 70,
      style: UI::HtmlDialog::STYLE_DIALOG
    )
    @extra_dialog.set_file(html_path)

    @extra_dialog.add_action_callback("sync_extra") do |_ctx|
      if (ext = selected_extra)
        sync_extra_scale_if_needed(ext)
      end
      push_selection_to_extra_studio
    end

    @extra_dialog.add_action_callback("apply_extra_data") do |_ctx, json_str|
      ext = selected_extra
      if ext
        t0 = Time.now
        data = JSON.parse(json_str)
        apply_extra_attrs(ext, data)
        ms = ((Time.now - t0) * 1000).round
        @extra_dialog.execute_script("setStatus('Da cap nhat (#{ms}ms)', true);")
      else
        @extra_dialog.execute_script("setStatus('Chua chon tam roi!', false);")
      end
    end

    @extra_dialog.add_action_callback("spawn_extra") do |_ctx, json_str|
      ov = (json_str && !json_str.to_s.empty?) ? (JSON.parse(json_str) rescue {}) : {}
      create_extra(ov)
      push_selection_to_extra_studio
    end

    @extra_dialog.add_action_callback("open_main_panel") do |_ctx|
      show_panel
    end

    @extra_dialog.show
    attach_observers
  end

  # ---------------- 7b. GIAO DIEN RIENG KHOET TU & DINH VI LO KY THUAT (CO HINH 2D/3D) ----------------
  def cutout_studio_payload(inst)
    return nil unless inst && inst.valid?
    cfg = read_params(inst)
    he_tu      = cfg["a02_he_tu"].to_i
    loai_mod   = cfg["u01_loai_mod"].to_i
    loai_mod   = 1 if loai_mod < 1 || loai_mod > 5
    rong       = [cfg["lenx"].to_f, 150.0].max
    saupb      = [cfg["leny"].to_f, 150.0].max
    cao        = [cfg["lenz"].to_f, 200.0].max
    cao_chan   = (he_tu == 2) ? 0.0 : [cfg["m01_cao_chan"].to_f, 0.0].max
    day_van    = [cfg["m02_day_van"].to_f, 9.0].max
    ket_cau    = cfg["m03_ket_cau"].to_i
    ket_cau    = 4 if ket_cau == 6 && he_tu != 1
    so_xa      = cfg["m04_so_xa"].to_i
    loai_pt    = (he_tu == 1) ? 0 : cfg["r01_loai_pthoat"].to_i
    cao_pt     = (loai_pt > 0) ? [cfg["r02_cao_pthoat"].to_f, 10.0].max : 0.0
    z_top      = cao - cao_pt

    loai_canh  = cfg["n01_loai_canh"].to_i
    tay_nam    = cfg["n02_tay_nam"].to_i
    day_kinh   = [cfg["n05_day_kinh"].to_f, 3.0].max
    is_go_cn   = (loai_canh == 1 || loai_canh == 2)
    is_go_tn   = (loai_canh == 5 || loai_canh == 6 || loai_canh == 7)
    is_go      = (is_go_cn || is_go_tn)
    w_bd       = cfg["w05_bien_dang"].to_s
    w_tay      = cfg["w07_tay_go"].to_s
    is_ll1d_h  = is_go_cn && %w[j_direct u_direct z_direct uj_direct uju_direct].include?(w_tay)
    d_canh_go  = is_go_tn ? 20.0 : (is_go_cn && w_bd == "shaker_skd_o" ? 23.0 : (is_ll1d_h ? 21.0 : 18.0))
    is_ck53    = (loai_canh == 4)
    pro_kinh   = is_ck53 ? [day_kinh - 2.0, 0.0].max : 0.0
    pro_cj     = ((is_ck53 && tay_nam == 3) || (is_go_cn && w_tay == "alu_c")) ? 2.0 : 0.0
    y_canh     = is_ck53 ? [pro_kinh, pro_cj].max : pro_cj
    y0_thung   = if loai_canh == 0
                   0.0
                 elsif loai_canh == 3
                   22.0
                 elsif loai_canh == 8
                   [[cfg["n24_day_khung_bv"].to_f, 16.0].max, 28.0].min + 2.0
                 elsif is_go
                   y_canh + d_canh_go + 2.0
                 else
                   y_canh + 20.0
                 end
    sauthung   = [saupb - y0_thung, 80.0].max
    bo_day_t   = (he_tu == 2) ? cfg["m08_bo_day_treo"].to_i : 0
    dtrum      = (ket_cau >= 4)
    nockin     = (he_tu == 2 || he_tu == 3 || so_xa == 3)
    sauhoi     = [2, 5, 7].include?(ket_cau) ? (sauthung - day_van) : sauthung
    hoi_z0     = cao_chan + ((dtrum && bo_day_t == 0) ? day_van : 0.0)
    hoi_z1     = z_top - ((dtrum && nockin) ? day_van : 0.0)
    day_lx     = dtrum ? rong : (rong - 2.0 * day_van)
    day_ly     = (ket_cau == 7) ? sauthung : sauhoi
    noc_ly     = (ket_cau == 7) ? sauthung : sauhoi
    hlx        = [2, 5, 7].include?(ket_cau) ? rong : (rong - 2.0 * day_van)
    hz         = [2, 5].include?(ket_cau) ? cao_chan : (cao_chan + ((bo_day_t == 0 || (bo_day_t == 2 && cfg["m09_huong_xa_day"].to_i == 1)) ? day_van : 0.0))
    hlz        = if [2, 5].include?(ket_cau)
                   z_top - cao_chan
                 elsif ket_cau == 7
                   z_top - hz - (nockin ? day_van : 0.0)
                 else
                   z_top - hz - ((nockin || (so_xa == 2 && cfg["m07_huong_xa"].to_i == 1)) ? day_van : 0.0)
                 end

    if loai_mod == 1
      panels = {
        "hau"      => { "u_len" => hlx.round(1),  "v_len" => [hlz, 40.0].max.round(1), "z_base" => hz.round(1), "exists" => (ket_cau != 6), "note" => "Tu dang o ket cau chau rua (hau 2 xa ho) - bam 'Doi sang Hau kin' de khoet Hau." },
        "day"      => { "u_len" => day_lx.round(1), "v_len" => day_ly.round(1), "z_base" => cao_chan.round(1), "exists" => (bo_day_t == 0), "note" => "Tu treo dang bo day (Hut mui / Gia bat)." },
        "noc"      => { "u_len" => (dtrum ? rong : (rong - 2.0 * day_van)).round(1), "v_len" => noc_ly.round(1), "z_base" => (z_top - day_van).round(1), "exists" => nockin, "note" => "Tu dang dung thanh giang tren (chua co Noc kin) - bam 'Bat Noc kin ngay' de khoet Noc." },
        "hoi_trai" => { "u_len" => sauhoi.round(1), "v_len" => [hoi_z1 - hoi_z0, 40.0].max.round(1), "z_base" => hoi_z0.round(1), "exists" => true, "note" => "" },
        "hoi_phai" => { "u_len" => sauhoi.round(1), "v_len" => [hoi_z1 - hoi_z0, 40.0].max.round(1), "z_base" => hoi_z0.round(1), "exists" => true, "note" => "" }
      }
    elsif loai_mod == 4
      tb_k = cfg["u06_tb_kieu"].to_i
      if tb_k == 3 || tb_k == 4
        h_tl = [[cfg["u07_tb_cao_duoi"].to_f, 1400.0].max, z_top - 220.0].min
        panels = {
          "hau"      => { "u_len" => (rong - 2.0 * day_van).round(1), "v_len" => [z_top - h_tl - 2.0 * day_van, 60.0].max.round(1), "z_base" => (h_tl + day_van).round(1), "exists" => (tb_k != 4), "note" => "Khoang may rua bat khong co Hau kin." },
          "day"      => { "u_len" => (rong - 2.0 * day_van).round(1), "v_len" => (sauthung - day_van).round(1), "z_base" => h_tl.round(1), "exists" => false, "note" => "Tu lanh / May rua bat dat truc tiep tren san (khong co Day tu)." },
          "noc"      => { "u_len" => (rong - 2.0 * day_van).round(1), "v_len" => sauthung.round(1), "z_base" => (z_top - day_van).round(1), "exists" => (tb_k != 4), "note" => "Khoang may rua bat dung xa gia cuong tren." },
          "hoi_trai" => { "u_len" => sauthung.round(1), "v_len" => z_top.round(1), "z_base" => 0.0, "exists" => true, "note" => "" },
          "hoi_phai" => { "u_len" => sauthung.round(1), "v_len" => z_top.round(1), "z_base" => 0.0, "exists" => true, "note" => "" }
        }
      else
        kc_tb   = (ket_cau < 1 || ket_cau > 7 || ket_cau == 6) ? 4 : ket_cau
        dt_tb   = [4, 5, 7].include?(kc_tb)
        sh_tb   = [2, 5, 7].include?(kc_tb) ? (sauthung - day_van) : sauthung
        dlx_tb  = dt_tb ? rong : (rong - 2.0 * day_van)
        dly_tb  = (kc_tb == 7) ? sauthung : sh_tb
        hlx_tb  = [2, 5, 7].include?(kc_tb) ? rong : (rong - 2.0 * day_van)
        hz_tb   = [2, 5].include?(kc_tb) ? cao_chan : (cao_chan + day_van)
        hlz_tb  = [2, 5].include?(kc_tb) ? (z_top - cao_chan) : (z_top - cao_chan - 2.0 * day_van)
        hz0_tb  = cao_chan + (dt_tb ? day_van : 0.0)
        hz1_tb  = z_top - (dt_tb ? day_van : 0.0)
        panels = {
          "hau"      => { "u_len" => hlx_tb.round(1), "v_len" => [hlz_tb, 60.0].max.round(1), "z_base" => hz_tb.round(1), "exists" => true, "note" => "" },
          "day"      => { "u_len" => dlx_tb.round(1), "v_len" => dly_tb.round(1), "z_base" => cao_chan.round(1), "exists" => true, "note" => "" },
          "noc"      => { "u_len" => dlx_tb.round(1), "v_len" => dly_tb.round(1), "z_base" => (z_top - day_van).round(1), "exists" => true, "note" => "" },
          "hoi_trai" => { "u_len" => sh_tb.round(1),  "v_len" => [hz1_tb - hz0_tb, 60.0].max.round(1), "z_base" => hz0_tb.round(1), "exists" => true, "note" => "" },
          "hoi_phai" => { "u_len" => sh_tb.round(1),  "v_len" => [hz1_tb - hz0_tb, 60.0].max.round(1), "z_base" => hz0_tb.round(1), "exists" => true, "note" => "" }
        }
      end
    elsif loai_mod == 2 || loai_mod == 3
      gk_p = cfg["u02_goc_kieu"].to_i; gk_p = 3 unless [1, 2, 3].include?(gk_p)
      gh_p = cfg["u05_goc_huong"].to_i
      is_w_p = (loai_mod == 3 || he_tu == 2)
      nockin_p = is_w_p || (so_xa == 3)
      z_w1_p = z_top - (nockin_p ? day_van : 0.0)
      z_h0_p = cao_chan + day_van
      hz_p = [z_w1_p - z_h0_p, 50.0].max
      if gk_p == 3
        kc_p = (ket_cau == 6) ? 4 : ket_cau
        dt_p = [4, 5, 7].include?(kc_p)
        sh_p = [2, 5, 7].include?(kc_p) ? (sauthung - day_van) : sauthung
        dlx_p = dt_p ? rong : (rong - 2.0 * day_van)
        dly_p = (kc_p == 7) ? sauthung : sh_p
        nly_p = (kc_p == 7) ? sauthung : sh_p
        hlx_p = [2, 5, 7].include?(kc_p) ? rong : (rong - 2.0 * day_van)
        hz_b  = [2, 5].include?(kc_p) ? cao_chan : (cao_chan + day_van)
        hlz_p = if [2, 5].include?(kc_p) then (z_top - cao_chan)
                elsif kc_p == 7 then (z_top - cao_chan - day_van - (nockin_p ? day_van : 0.0))
                else (z_top - cao_chan - day_van - ((nockin_p || (so_xa == 2 && cfg["m07_huong_xa"].to_i == 1)) ? day_van : 0.0))
                end
        hz0_p = cao_chan + (dt_p ? day_van : 0.0)
        hz1_p = z_top - ((dt_p && nockin_p) ? day_van : 0.0)
        panels = {
          "hau"      => { "u_len" => hlx_p.round(1), "v_len" => [hlz_p, 40.0].max.round(1), "z_base" => hz_b.round(1), "exists" => true, "note" => "" },
          "day"      => { "u_len" => dlx_p.round(1), "v_len" => dly_p.round(1), "z_base" => cao_chan.round(1), "exists" => true, "note" => "", "shape" => "rect" },
          "noc"      => { "u_len" => dlx_p.round(1), "v_len" => nly_p.round(1), "z_base" => (z_top - day_van).round(1), "exists" => nockin_p, "note" => "Tu goc mu dung thanh giang - bam 'Bat Noc kin ngay' de khoet Noc.", "shape" => "rect" },
          "hoi_trai" => { "u_len" => sh_p.round(1),  "v_len" => [hz1_p - hz0_p, 40.0].max.round(1), "z_base" => hz0_p.round(1), "exists" => true, "note" => "" },
          "hoi_phai" => { "u_len" => sh_p.round(1),  "v_len" => [hz1_p - hz0_p, 40.0].max.round(1), "z_base" => hz0_p.round(1), "exists" => true, "note" => "" }
        }
      else
        sx_def = is_w_p ? 350.0 : 600.0
        sx_p = [[cfg["u03_goc_sau_x"].to_f, 180.0].max, rong - 120.0].min
        sy_p = [[cfg["u04_goc_sau_y"].to_f, 180.0].max, saupb - 120.0].min
        sx_p = [sx_def, rong - 150.0].min if sx_p <= 0.1
        sx_t = [sx_p - y0_thung, 100.0].max
        sy_t = [sy_p - y0_thung, 100.0].max
        dx_p = [rong - sx_p, 50.0].max; dy_p = [saupb - sy_p, 50.0].max; lp = Math.hypot(dx_p, dy_p)
        x1_p = [sx_p - y0_thung * (lp / dy_p), 80.0].max
        y2_p = [(saupb - sy_p) + y0_thung * (lp / dx_p), saupb - 80.0].min
        x2_p = [(rong - sx_p) + y0_thung * (lp / dy_p), rong - 80.0].min
        y1_p = [(saupb - sy_p) + y0_thung * (lp / dx_p), saupb - 80.0].min
        sh_code = (gk_p == 1) ? (gh_p == 1 ? "l1" : "l2") : (gh_p == 1 ? "d1" : "d2")
        u_hl = (gk_p == 1) ? ((gh_p == 1) ? (saupb - day_van) : sy_t) : ((gh_p == 1) ? (saupb - day_van) : (saupb - y1_p))
        u_hr = (gk_p == 1) ? ((gh_p == 1) ? sy_t : (saupb - day_van)) : ((gh_p == 1) ? (saupb - y2_p) : (saupb - day_van))
        panels = {
          "hau"      => { "u_len" => (rong - 2.0 * day_van).round(1), "v_len" => hz_p.round(1), "z_base" => z_h0_p.round(1), "exists" => true, "note" => "" },
          "day"      => { "u_len" => rong.round(1), "v_len" => saupb.round(1), "z_base" => cao_chan.round(1), "exists" => true, "note" => "", "shape" => sh_code, "sx_t" => sx_t.round(1), "sy_t" => sy_t.round(1), "x1" => x1_p.round(1), "y2" => y2_p.round(1), "x2" => x2_p.round(1), "y1" => y1_p.round(1) },
          "noc"      => { "u_len" => rong.round(1), "v_len" => saupb.round(1), "z_base" => (z_top - day_van).round(1), "exists" => nockin_p, "note" => "Tu goc dang dung xa chu L/Vat - bam 'Bat Noc kin ngay' de khoet Noc.", "shape" => sh_code, "sx_t" => sx_t.round(1), "sy_t" => sy_t.round(1), "x1" => x1_p.round(1), "y2" => y2_p.round(1), "x2" => x2_p.round(1), "y1" => y1_p.round(1) },
          "hoi_trai" => { "u_len" => [u_hl, 80.0].max.round(1), "v_len" => hz_p.round(1), "z_base" => z_h0_p.round(1), "exists" => true, "note" => "" },
          "hoi_phai" => { "u_len" => [u_hr, 80.0].max.round(1), "v_len" => hz_p.round(1), "z_base" => z_h0_p.round(1), "exists" => true, "note" => "" }
        }
      end
    else
      h_std = [z_top - cao_chan - 2.0 * day_van, 60.0].max
      z_std = cao_chan + day_van
      panels = {
        "hau"      => { "u_len" => (rong - 2.0 * day_van).round(1), "v_len" => h_std.round(1), "z_base" => z_std.round(1), "exists" => true, "note" => "" },
        "day"      => { "u_len" => rong.round(1), "v_len" => sauthung.round(1), "z_base" => cao_chan.round(1), "exists" => true, "note" => "" },
        "noc"      => { "u_len" => rong.round(1), "v_len" => sauthung.round(1), "z_base" => (z_top - day_van).round(1), "exists" => true, "note" => "" },
        "hoi_trai" => { "u_len" => sauthung.round(1), "v_len" => h_std.round(1), "z_base" => z_std.round(1), "exists" => true, "note" => "" },
        "hoi_phai" => { "u_len" => sauthung.round(1), "v_len" => h_std.round(1), "z_base" => z_std.round(1), "exists" => true, "note" => "" }
      }
    end

    {
      "cab" => {
        "name"     => cfg["a01_ten_module"].to_s,
        "rong"     => rong.round(1),
        "sau"      => saupb.round(1),
        "sauthung" => sauthung.round(1),
        "cao"      => cao.round(1),
        "cao_chan" => cao_chan.round(1),
        "day_van"  => day_van.round(1),
        "he_tu"    => he_tu,
        "loai_mod" => loai_mod
      },
      "panels" => panels,
      "holes"  => parse_cutouts(cfg["k01_khoet_lo"])
    }
  end

  def push_selection_to_cutout_studio
    return unless @cutout_dialog && @cutout_dialog.visible?
    if (inst = selected_cabinet)
      json = JSON.generate(cutout_studio_payload(inst))
      @cutout_dialog.execute_script("loadStudioPayload(#{json});")
    else
      @cutout_dialog.execute_script("loadStudioPayload(null);")
    end
  end

  def show_cutout_studio
    if respond_to?(:ensure_feature_access!)
      return unless ensure_feature_access!("quote_module", "Khấu Tủ Đa Hạng Mục & Định Vị Lỗ NB") { show_cutout_studio }
    end
    if @cutout_dialog && @cutout_dialog.visible?
      @cutout_dialog.bring_to_front
      push_selection_to_cutout_studio
      return
    end

    html_path = File.join(plugin_dir, "cutout_studio.html")
    unless File.exist?(html_path)
      UI.messagebox("Chua tim thay file cutout_studio.html trong #{plugin_dir}!\nHay cap nhat day du goi V#{VERSION}.")
      return
    end

    @cutout_dialog = UI::HtmlDialog.new(
      dialog_title: "NB Khoet Tu & Dinh Vi Lo Ky Thuat (V#{VERSION})",
      preferences_key: "NB_TuBep_Pro_V48.0_CutoutStudio",
      scrollable: false,
      resizable: true,
      width: 900,
      height: 690,
      min_width: 760,
      min_height: 560,
      left: 110,
      top: 60,
      style: UI::HtmlDialog::STYLE_DIALOG
    )
    @cutout_dialog.set_file(html_path)

    @cutout_dialog.add_action_callback("sync_cutout") do |_ctx|
      if (inst = selected_cabinet)
        sync_scale_if_needed(inst)
      end
      push_selection_to_cutout_studio
    end

    @cutout_dialog.add_action_callback("save_cutouts") do |_ctx, json_str|
      inst = selected_cabinet
      if inst
        t0 = Time.now
        apply_attrs(inst, { "k01_khoet_lo" => json_str.to_s })
        ms = ((Time.now - t0) * 1000).round
        @cutout_dialog.execute_script("setStatus('Da khoet 3D (#{ms}ms)', true);")
        if @dialog && @dialog.visible?
          json = JSON.generate(read_params(inst))
          @dialog.execute_script("loadExtraData(null); loadData(#{json});")
        end
      else
        @cutout_dialog.execute_script("setStatus('Chua chon tu NB!', false);")
      end
    end

    @cutout_dialog.add_action_callback("enable_panel") do |_ctx, panel_type|
      inst = selected_cabinet
      if inst
        if panel_type.to_s == "noc"
          apply_attrs(inst, { "m04_so_xa" => 3 })
        elsif panel_type.to_s == "hau"
          apply_attrs(inst, { "m03_ket_cau" => 4 })
        end
        push_selection_to_panel
      end
    end

    @cutout_dialog.add_action_callback("open_main_panel") do |_ctx|
      show_panel
    end

    @cutout_dialog.show
    attach_observers
  end


  # ============================================================================
  # UNG DUNG RIENG: NB DIM TU PRO V47.0 (DIM CHI TIET + QUET TOAN BO & DIM TONG)
  # ============================================================================
  def fmt_mm(val)
    v = val.to_f
    ((v - v.round).abs < 0.06) ? v.round.to_s : format("%.1f", v)
  end

  def dim_lbl(val, prefix_txt, use_prefix)
    s = fmt_mm(val)
    (use_prefix && prefix_txt && !prefix_txt.empty?) ? "#{prefix_txt}: #{s}" : s
  end

  def all_nb_cabinets(model = Sketchup.active_model)
    return [] unless model
    model.active_entities.grep(Sketchup::ComponentInstance).select { |c| c.valid? && is_nb_cabinet?(c) }
  end

  def selected_nb_cabinets(model = Sketchup.active_model)
    return [] unless model
    model.selection.grep(Sketchup::ComponentInstance).select { |c| c.valid? && is_nb_cabinet?(c) }
  end

  def cab_uid(inst)
    (inst.respond_to?(:persistent_id) && inst.persistent_id.to_i > 0) ? inst.persistent_id.to_s : inst.object_id.to_s
  end

  def load_dim_opts
    opts = DEFAULT_DIM_OPTS.dup
    raw = Sketchup.read_default(PREF_DIM, "opts_json", "")
    if raw && !raw.to_s.empty?
      parsed = JSON.parse(raw.to_s) rescue nil
      opts.merge!(parsed) if parsed.is_a?(Hash)
    end
    opts
  end

  def save_dim_opts(opts)
    Sketchup.write_default(PREF_DIM, "opts_json", JSON.generate(opts)) rescue nil
  end

  def add_dim_line(ents, p1, p2, off_vec, tag, mat, label = nil, arrow_type = 1)
    return nil if p1.nil? || p2.nil? || p1.distance(p2) < 1.0.mm
    dim = ents.add_dimension_linear(p1, p2, off_vec)
    return nil unless dim
    dim.layer = tag if tag
    dim.material = mat if mat
    if dim.respond_to?(:arrow_type=)
      at = case arrow_type.to_i
           when 2 then Sketchup::Dimension::ARROW_CLOSED
           when 3 then Sketchup::Dimension::ARROW_DOT
           else        Sketchup::Dimension::ARROW_SLASH
           end rescue nil
      dim.arrow_type = at if at
    end
    if dim.respond_to?(:aligned_text_position=)
      dim.aligned_text_position = Sketchup::DimensionLinear::TEXT_ABOVE rescue nil
    end
    if label && !label.to_s.empty? && dim.respond_to?(:text=)
      dim.text = label.to_s
    end
    dim
  rescue => _e
    nil
  end

  def add_dim_text(ents, text_str, pt, vec, tag, mat)
    return nil if text_str.to_s.strip.empty?
    t = ents.add_text(text_str.to_s, pt, vec)
    return nil unless t
    t.layer = tag if tag
    t.material = mat if mat
    t
  rescue => _e
    nil
  end

  def clear_dim_groups(model, scope = "all", target_cabs = [])
    return 0 unless model
    pids = target_cabs.map { |c| cab_uid(c) }
    removed = 0
    model.active_entities.grep(Sketchup::Group).dup.each do |g|
      next unless g.valid?
      kind = g.get_attribute(DICT_DIM, "kind")
      next unless kind
      if scope == "all"
        g.erase!
        removed += 1
      elsif scope == "total"
        if kind == "total_dim"
          g.erase!
          removed += 1
        end
      elsif scope == "selected"
        cpid = g.get_attribute(DICT_DIM, "cab_pid").to_s
        if kind == "cab_dim" && pids.include?(cpid)
          g.erase!
          removed += 1
        elsif kind == "total_dim" && pids.size >= 2
          g.erase!
          removed += 1
        end
      end
    end
    removed
  end

  def analyze_cabinet_for_dim(inst)
    cfg = read_params(inst)
    tr  = inst.transformation
    rong      = [cfg["lenx"].to_f, 150.0].max
    saupb     = [cfg["leny"].to_f, 150.0].max
    cao       = [cfg["lenz"].to_f, 200.0].max
    he_tu     = cfg["a02_he_tu"].to_i
    loai_mod  = cfg["u01_loai_mod"].to_i
    loai_mod  = 1 if loai_mod < 1 || loai_mod > 5
    cao_chan  = (he_tu == 2) ? 0.0 : [cfg["m01_cao_chan"].to_f, 0.0].max
    day_van   = [cfg["m02_day_van"].to_f, 9.0].max
    ket_cau   = cfg["m03_ket_cau"].to_i
    so_xa     = cfg["m04_so_xa"].to_i
    loai_pt   = (he_tu == 1) ? 0 : cfg["r01_loai_pthoat"].to_i
    cao_pt    = (loai_pt > 0) ? [cfg["r02_cao_pthoat"].to_f, 10.0].max : 0.0
    z_top     = cao - cao_pt

    loai_canh = cfg["n01_loai_canh"].to_i
    tay_nam   = cfg["n02_tay_nam"].to_i
    day_kinh  = [cfg["n05_day_kinh"].to_f, 3.0].max
    is_go_cn  = (loai_canh == 1 || loai_canh == 2)
    is_go_tn  = (loai_canh == 5 || loai_canh == 6 || loai_canh == 7)
    is_go     = (is_go_cn || is_go_tn)
    w_bd      = cfg["w05_bien_dang"].to_s
    w_tay     = cfg["w07_tay_go"].to_s
    is_ll1d   = is_go_cn && %w[j_direct u_direct z_direct uj_direct uju_direct].include?(w_tay)
    d_canh_go = is_go_tn ? 20.0 : (is_go_cn && w_bd == "shaker_skd_o" ? 23.0 : (is_ll1d ? 21.0 : 18.0))
    is_ck53   = (loai_canh == 4)
    pro_kinh  = is_ck53 ? [day_kinh - 2.0, 0.0].max : 0.0
    pro_cj    = ((is_ck53 && tay_nam == 3) || (is_go_cn && w_tay == "alu_c")) ? 2.0 : 0.0
    y_canh    = is_ck53 ? [pro_kinh, pro_cj].max : pro_cj
    y0_thung  = if loai_canh == 0
                  0.0
                elsif loai_canh == 3
                  22.0
                elsif loai_canh == 8
                  [[cfg["n24_day_khung_bv"].to_f, 16.0].max, 28.0].min + 2.0
                elsif is_go
                  y_canh + d_canh_go + 2.0
                else
                  y_canh + 20.0
                end
    sauthung  = [saupb - y0_thung, 80.0].max

    corners_w = [
      [0, 0, 0], [rong, 0, 0], [rong, saupb, 0], [0, saupb, 0],
      [0, 0, cao], [rong, 0, cao], [rong, saupb, cao], [0, saupb, cao]
    ].map { |cx, cy, cz| Geom::Point3d.new(cx.mm, cy.mm, cz.mm).transform(tr) }
    xs = corners_w.map { |p| p.x.to_mm }
    ys = corners_w.map { |p| p.y.to_mm }
    zs = corners_w.map { |p| p.z.to_mm }

    yw = Geom::Vector3d.new(0, 1, 0).transform(tr).normalize
    facing = if yw.y.abs >= yw.x.abs
               (yw.y >= 0.0) ? :front_y : :back_y
             else
               (yw.x >= 0.0) ? :left_x : :right_x
             end

    {
      inst: inst, cfg: cfg, tr: tr, uid: cab_uid(inst),
      name: cfg["a01_ten_module"].to_s,
      he_tu: he_tu, loai_mod: loai_mod, ket_cau: ket_cau, so_xa: so_xa,
      rong: rong, saupb: saupb, cao: cao,
      cao_chan: cao_chan, cao_pt: cao_pt, z_top: z_top, day_van: day_van,
      y0_thung: y0_thung, sauthung: sauthung, loai_canh: loai_canh,
      xmin: xs.min, xmax: xs.max, ymin: ys.min, ymax: ys.max, zmin: zs.min, zmax: zs.max,
      facing: facing,
      holes: parse_cutouts(cfg["k01_khoet_lo"])
    }
  end

  def group_cabinets_into_runs(infos)
    runs = []
    infos.each do |inf|
      along_x = (inf[:facing] == :front_y || inf[:facing] == :back_y)
      perp_c  = along_x ? ((inf[:ymin] + inf[:ymax]) * 0.5) : ((inf[:xmin] + inf[:xmax]) * 0.5)
      z_mid   = (inf[:zmin] + inf[:zmax]) * 0.5
      matched = runs.find do |r|
        r[:he_tu] == inf[:he_tu] && r[:facing] == inf[:facing] &&
          (r[:perp_avg] - perp_c).abs < 420.0 && (r[:z_avg] - z_mid).abs < 400.0
      end
      if matched
        matched[:cabs] << inf
        n = matched[:cabs].size.to_f
        matched[:perp_avg] = ((matched[:perp_avg] * (n - 1.0)) + perp_c) / n
        matched[:z_avg]    = ((matched[:z_avg] * (n - 1.0)) + z_mid) / n
      else
        runs << { he_tu: inf[:he_tu], facing: inf[:facing], along_x: along_x, perp_avg: perp_c, z_avg: z_mid, cabs: [inf] }
      end
    end
    runs.each do |r|
      r[:cabs].sort_by! { |c| r[:along_x] ? c[:xmin] : c[:ymin] }
      r[:min_s] = r[:along_x] ? r[:cabs].map { |c| c[:xmin] }.min : r[:cabs].map { |c| c[:ymin] }.min
      r[:max_s] = r[:along_x] ? r[:cabs].map { |c| c[:xmax] }.max : r[:cabs].map { |c| c[:ymax] }.max
      r[:span]  = r[:max_s] - r[:min_s]
      r[:xmin]  = r[:cabs].map { |c| c[:xmin] }.min
      r[:xmax]  = r[:cabs].map { |c| c[:xmax] }.max
      r[:ymin]  = r[:cabs].map { |c| c[:ymin] }.min
      r[:ymax]  = r[:cabs].map { |c| c[:ymax] }.max
      r[:zmin]  = r[:cabs].map { |c| c[:zmin] }.min
      r[:zmax]  = r[:cabs].map { |c| c[:zmax] }.max
    end
    runs
  end

  def dim_single_cabinet(model, inf, opts, multi_ctx = {})
    tags      = ensure_tags(model)
    tag_dt    = tags["10_Dim_Chi_Tiet"]
    mat_dt    = ensure_hex_mat(model, "NB_DimDetail", opts["color_detail"], 1.0, "#0284C7")
    arr_t     = opts["arrow_type"].to_i
    use_pfx   = !!opts["prefix"]
    vmode     = opts["view_mode"].to_i
    off       = [[opts["offset_mm"].to_f, 40.0].max, 450.0].min
    is_multi  = !!multi_ctx[:is_multi]
    has_r_nb  = !!multi_ctx[:has_right_neighbor]
    has_l_nb  = !!multi_ctx[:has_left_neighbor]
    same_d_nb = !!multi_ctx[:same_depth_neighbor]

    cfg = inf[:cfg]
    tr  = inf[:tr]
    rong = inf[:rong]; saupb = inf[:saupb]; cao = inf[:cao]
    cao_chan = inf[:cao_chan]; cao_pt = inf[:cao_pt]; z_top = inf[:z_top]
    y0_thung = inf[:y0_thung]; sauthung = inf[:sauthung]; day_van = inf[:day_van]
    he_tu = inf[:he_tu]; loai_mod = inf[:loai_mod]

    pt  = lambda { |x, y, z| Geom::Point3d.new(x.mm, y.mm, z.mm).transform(tr) }
    vec = lambda { |vx, vy, vz| Geom::Vector3d.new(vx.mm, vy.mm, vz.mm).transform(tr) }

    grp = model.active_entities.add_group
    grp.name  = "NB_Dim_#{inf[:name].gsub(/[^a-zA-Z0-9_\- ]/, '')}"
    grp.layer = tag_dt
    grp.set_attribute(DICT_DIM, "kind", "cab_dim")
    grp.set_attribute(DICT_DIM, "cab_pid", inf[:uid])
    ents = grp.entities

    is_wall  = (he_tu == 2 || loai_mod == 3)
    w_z_base = is_wall ? cao : 0.0
    w_off_v  = case vmode
               when 2 then is_wall ? vec.call(0, 0, off) : vec.call(0, 0, -off)
               when 3 then vec.call(0, -off, 0)
               else        is_wall ? vec.call(0, -off * 0.55, off * 0.75) : vec.call(0, -off, 0)
               end

    if opts["overall"]
      add_dim_line(ents, pt.call(0, 0, w_z_base), pt.call(rong, 0, w_z_base), w_off_v, tag_dt, mat_dt, dim_lbl(rong, "R", use_pfx), arr_t)
    end

    draw_side_h = !is_multi || !has_r_nb
    if draw_side_h
      hx_x = rong
      h_off1 = vec.call(off * 0.75, 0, 0)
      h_off2 = vec.call(off * 1.55, 0, 0)
      if opts["height_parts"]
        add_dim_line(ents, pt.call(hx_x, 0, 0), pt.call(hx_x, 0, cao_chan), h_off1, tag_dt, mat_dt, dim_lbl(cao_chan, "Chan", use_pfx), arr_t) if cao_chan > 1.0
        add_dim_line(ents, pt.call(hx_x, 0, cao_chan), pt.call(hx_x, 0, z_top), h_off1, tag_dt, mat_dt, dim_lbl(z_top - cao_chan, "Thung", use_pfx), arr_t)
        add_dim_line(ents, pt.call(hx_x, 0, z_top), pt.call(hx_x, 0, cao), h_off1, tag_dt, mat_dt, dim_lbl(cao_pt, "Phao", use_pfx), arr_t) if cao_pt > 1.0
      end
      if opts["overall"]
        ho_tot = opts["height_parts"] ? h_off2 : h_off1
        add_dim_line(ents, pt.call(hx_x, 0, 0), pt.call(hx_x, 0, cao), ho_tot, tag_dt, mat_dt, dim_lbl(cao, "C", use_pfx), arr_t)
      end
    end

    draw_depth = !is_multi || !has_r_nb || !same_d_nb
    if draw_depth && (opts["overall"] || opts["depth_parts"])
      dx_x = rong
      d_off1 = (vmode == 3) ? vec.call(off * 0.7, 0, 0) : vec.call(0, 0, off * 0.55)
      d_off2 = (vmode == 3) ? vec.call(off * 1.4, 0, 0) : vec.call(0, 0, off * 1.15)
      if opts["depth_parts"] && y0_thung > 2.0
        add_dim_line(ents, pt.call(dx_x, y0_thung, cao), pt.call(dx_x, saupb, cao), d_off1, tag_dt, mat_dt, dim_lbl(sauthung, "SauThung", use_pfx), arr_t)
      end
      if opts["overall"]
        do_tot = (opts["depth_parts"] && y0_thung > 2.0) ? d_off2 : d_off1
        add_dim_line(ents, pt.call(dx_x, 0, cao), pt.call(dx_x, saupb, cao), do_tot, tag_dt, mat_dt, dim_lbl(saupb, "S", use_pfx), arr_t)
      end
    end

    if opts["front_details"]
      khe_tren = [cfg["p01_khe_tren"].to_f, 0.0].max
      khe_duoi = [cfg["p04_khe_duoi"].to_f, 0.0].max
      khe_trai = [cfg["p02_khe_trai"].to_f, 0.0].max
      khe_phai = [cfg["p03_khe_phai"].to_f, 0.0].max
      khe_giua = [cfg["p05_khe_giua"].to_f, 0.0].max
      z_canh   = cao_chan + khe_duoi
      h_canh   = [z_top - cao_chan - khe_tren - khe_duoi, 50.0].max

      if loai_mod == 2 || loai_mod == 3
        gk = cfg["u02_goc_kieu"].to_i; gk = 3 unless [1, 2, 3].include?(gk)
        gh = cfg["u05_goc_huong"].to_i; gh = 1 unless [1, 2].include?(gh)
        sx = [[cfg["u03_goc_sau_x"].to_f, 180.0].max, rong - 120.0].min
        sy = [[cfg["u04_goc_sau_y"].to_f, 180.0].max, saupb - 120.0].min
        if gk == 3
          rc_w = [[cfg["u17_goc_rong_canh"].to_f, 180.0].max, rong - 180.0].min
          ph_m = cfg["u19_goc_phao"].to_i
          ph_w = (ph_m > 0) ? [[cfg["u20_goc_rong_phao"].to_f, 18.0].max, 150.0].min : 0.0
          z_f  = z_canh + h_canh * 0.5
          f_ov = vec.call(0, -off * 0.52, 0)
          if gh == 1
            x_dl = rong - khe_phai - rc_w
            add_dim_line(ents, pt.call(x_dl, 0, z_f), pt.call(rong - khe_phai, 0, z_f), f_ov, tag_dt, mat_dt, dim_lbl(rc_w, "Canh", use_pfx), arr_t)
            add_dim_line(ents, pt.call(x_dl - ph_w, 0, z_f), pt.call(x_dl, 0, z_f), f_ov, tag_dt, mat_dt, dim_lbl(ph_w, "Phao", use_pfx), arr_t) if ph_w > 5.0
            add_dim_line(ents, pt.call(0, 0, z_f), pt.call(x_dl - ph_w, 0, z_f), f_ov, tag_dt, mat_dt, dim_lbl(x_dl - ph_w, "BitGoc", use_pfx), arr_t) if (x_dl - ph_w) > 30.0
          else
            x_dr = khe_trai + rc_w
            add_dim_line(ents, pt.call(khe_trai, 0, z_f), pt.call(x_dr, 0, z_f), f_ov, tag_dt, mat_dt, dim_lbl(rc_w, "Canh", use_pfx), arr_t)
            add_dim_line(ents, pt.call(x_dr, 0, z_f), pt.call(x_dr + ph_w, 0, z_f), f_ov, tag_dt, mat_dt, dim_lbl(ph_w, "Phao", use_pfx), arr_t) if ph_w > 5.0
            add_dim_line(ents, pt.call(x_dr + ph_w, 0, z_f), pt.call(rong, 0, z_f), f_ov, tag_dt, mat_dt, dim_lbl(rong - x_dr - ph_w, "BitGoc", use_pfx), arr_t) if (rong - x_dr - ph_w) > 30.0
          end
        elsif gk == 2
          dx_d = [rong - sx, 50.0].max; dy_d = [saupb - sy, 50.0].max
          dl   = Math.hypot(dx_d, dy_d)
          if gh == 1
            add_dim_line(ents, pt.call(0, 0, cao), pt.call(sx, 0, cao), vec.call(0, -off * 0.55, 0), tag_dt, mat_dt, dim_lbl(sx, "NhanhX", use_pfx), arr_t)
            add_dim_line(ents, pt.call(rong, saupb - sy, cao), pt.call(rong, saupb, cao), vec.call(off * 0.55, 0, 0), tag_dt, mat_dt, dim_lbl(sy, "NhanhY", use_pfx), arr_t)
            nx_o = (dy_d / dl) * (off * 0.65); ny_o = -(dx_d / dl) * (off * 0.65)
            add_dim_line(ents, pt.call(sx, 0, z_canh + h_canh * 0.5), pt.call(rong, saupb - sy, z_canh + h_canh * 0.5), vec.call(nx_o, ny_o, 0), tag_dt, mat_dt, dim_lbl(dl, "CanhVat", use_pfx), arr_t)
          else
            add_dim_line(ents, pt.call(rong - sx, 0, cao), pt.call(rong, 0, cao), vec.call(0, -off * 0.55, 0), tag_dt, mat_dt, dim_lbl(sx, "NhanhX", use_pfx), arr_t)
            add_dim_line(ents, pt.call(0, saupb - sy, cao), pt.call(0, saupb, cao), vec.call(-off * 0.55, 0, 0), tag_dt, mat_dt, dim_lbl(sy, "NhanhY", use_pfx), arr_t)
            nx_o = -(dy_d / dl) * (off * 0.65); ny_o = -(dx_d / dl) * (off * 0.65)
            add_dim_line(ents, pt.call(0, saupb - sy, z_canh + h_canh * 0.5), pt.call(rong - sx, 0, z_canh + h_canh * 0.5), vec.call(nx_o, ny_o, 0), tag_dt, mat_dt, dim_lbl(dl, "CanhVat", use_pfx), arr_t)
          end
        else
          if gh == 1
            add_dim_line(ents, pt.call(0, 0, cao), pt.call(sx, 0, cao), vec.call(0, -off * 0.55, 0), tag_dt, mat_dt, dim_lbl(sx, "SauX", use_pfx), arr_t)
            add_dim_line(ents, pt.call(rong, saupb - sy, cao), pt.call(rong, saupb, cao), vec.call(off * 0.55, 0, 0), tag_dt, mat_dt, dim_lbl(sy, "SauY", use_pfx), arr_t)
            add_dim_line(ents, pt.call(sx, saupb - sy, z_canh + h_canh * 0.5), pt.call(rong, saupb - sy, z_canh + h_canh * 0.5), vec.call(0, -off * 0.55, 0), tag_dt, mat_dt, dim_lbl(rong - sx, "CanhA", use_pfx), arr_t)
            add_dim_line(ents, pt.call(sx, 0, z_canh + h_canh * 0.5), pt.call(sx, saupb - sy, z_canh + h_canh * 0.5), vec.call(off * 0.55, 0, 0), tag_dt, mat_dt, dim_lbl(saupb - sy, "CanhB", use_pfx), arr_t)
          else
            add_dim_line(ents, pt.call(rong - sx, 0, cao), pt.call(rong, 0, cao), vec.call(0, -off * 0.55, 0), tag_dt, mat_dt, dim_lbl(sx, "SauX", use_pfx), arr_t)
            add_dim_line(ents, pt.call(0, saupb - sy, cao), pt.call(0, saupb, cao), vec.call(-off * 0.55, 0, 0), tag_dt, mat_dt, dim_lbl(sy, "SauY", use_pfx), arr_t)
            add_dim_line(ents, pt.call(0, saupb - sy, z_canh + h_canh * 0.5), pt.call(rong - sx, saupb - sy, z_canh + h_canh * 0.5), vec.call(0, -off * 0.55, 0), tag_dt, mat_dt, dim_lbl(rong - sx, "CanhA", use_pfx), arr_t)
            add_dim_line(ents, pt.call(rong - sx, 0, z_canh + h_canh * 0.5), pt.call(rong - sx, saupb - sy, z_canh + h_canh * 0.5), vec.call(-off * 0.55, 0, 0), tag_dt, mat_dt, dim_lbl(saupb - sy, "CanhB", use_pfx), arr_t)
          end
        end
      elsif loai_mod == 4
        tbk = cfg["u06_tb_kieu"].to_i
        if tbk == 1 || tbk == 2
          cd = [cfg["u07_tb_cao_duoi"].to_f, 150.0].max
          c1 = [cfg["u08_tb_cao_1"].to_f, 200.0].max
          c2 = (tbk == 2) ? [cfg["u09_tb_cao_2"].to_f, 0.0].max : 0.0
          z1 = cao_chan + cd; z2 = z1 + c1; z3 = z2 + c2
          fv = is_multi ? vec.call(0, -off * 0.55, 0) : vec.call(-off * 0.65, 0, 0)
          fx = is_multi ? (rong * 0.5) : 0.0
          add_dim_line(ents, pt.call(fx, 0, cao_chan), pt.call(fx, 0, z1), fv, tag_dt, mat_dt, dim_lbl(cd, "K.Duoi", use_pfx), arr_t)
          add_dim_line(ents, pt.call(fx, 0, z1), pt.call(fx, 0, z2), fv, tag_dt, mat_dt, dim_lbl(c1, "TB1", use_pfx), arr_t)
          add_dim_line(ents, pt.call(fx, 0, z2), pt.call(fx, 0, z3), fv, tag_dt, mat_dt, dim_lbl(c2, "TB2", use_pfx), arr_t) if c2 > 50.0
          tb_mo_t = cfg["u25_tb_mo_tren"].to_i
          tb_htop = z_top - z3
          if tb_htop > 60.0
            if tb_mo_t == 5
              tl_tb = [[cfg["u38_tb_ty_le_hf"].to_f, 30.0].max, 70.0].min
              h_t_d = [tb_htop - khe_giua - khe_tren, 80.0].max
              hb_tb = [(h_t_d - khe_giua) * (tl_tb / 100.0), 80.0].max
              ht_tb = [h_t_d - khe_giua - hb_tb, 80.0].max
              z0_tb = z3 + khe_giua
              add_dim_line(ents, pt.call(fx, 0, z0_tb), pt.call(fx, 0, z0_tb + hb_tb), fv, tag_dt, mat_dt, dim_lbl(hb_tb, "TB.HF.Duoi", use_pfx), arr_t)
              add_dim_line(ents, pt.call(fx, 0, z0_tb + hb_tb + khe_giua), pt.call(fx, 0, z0_tb + h_t_d), fv, tag_dt, mat_dt, dim_lbl(ht_tb, "TB.HF.Tren", use_pfx), arr_t)
            elsif tb_mo_t == 4
              tn_tb_n = { 2 => "TB.HK", 3 => "TB.HL", 4 => "TB.HS", 5 => "TB.HKS", 6 => "TB.Piston" }[cfg["u36_tb_tay_nang"].to_i] || "TB.Lat"
              add_dim_line(ents, pt.call(fx, 0, z3), pt.call(fx, 0, z_top), fv, tag_dt, mat_dt, dim_lbl(tb_htop, tn_tb_n, use_pfx), arr_t)
            else
              add_dim_line(ents, pt.call(fx, 0, z3), pt.call(fx, 0, z_top), fv, tag_dt, mat_dt, dim_lbl(tb_htop, "K.Tren", use_pfx), arr_t)
            end
          end
        elsif tbk == 3
          htl = [[cfg["u07_tb_cao_duoi"].to_f, 1400.0].max, z_top - 220.0].min
          fv  = is_multi ? vec.call(0, -off * 0.55, 0) : vec.call(-off * 0.65, 0, 0)
          fx  = is_multi ? (rong * 0.5) : 0.0
          tb_mo_t = cfg["u25_tb_mo_tren"].to_i
          tb_htop = z_top - htl
          add_dim_line(ents, pt.call(fx, 0, 0), pt.call(fx, 0, htl), fv, tag_dt, mat_dt, dim_lbl(htl, "HocTL", use_pfx), arr_t)
          if tb_htop > 60.0
            if tb_mo_t == 5
              tl_tb = [[cfg["u38_tb_ty_le_hf"].to_f, 30.0].max, 70.0].min
              h_t_d = [tb_htop - khe_tren - 2.0, 120.0].max
              hb_tb = [(h_t_d - khe_giua) * (tl_tb / 100.0), 80.0].max
              ht_tb = [h_t_d - khe_giua - hb_tb, 80.0].max
              add_dim_line(ents, pt.call(fx, 0, htl + 2.0), pt.call(fx, 0, htl + 2.0 + hb_tb), fv, tag_dt, mat_dt, dim_lbl(hb_tb, "TL.HF.Duoi", use_pfx), arr_t)
              add_dim_line(ents, pt.call(fx, 0, htl + 2.0 + hb_tb + khe_giua), pt.call(fx, 0, htl + 2.0 + h_t_d), fv, tag_dt, mat_dt, dim_lbl(ht_tb, "TL.HF.Tren", use_pfx), arr_t)
            elsif tb_mo_t == 4
              tn_tb_n = { 2 => "TL.HK", 3 => "TL.HL", 4 => "TL.HS", 5 => "TL.HKS", 6 => "TL.Piston" }[cfg["u36_tb_tay_nang"].to_i] || "TL.Lat"
              add_dim_line(ents, pt.call(fx, 0, htl), pt.call(fx, 0, z_top), fv, tag_dt, mat_dt, dim_lbl(tb_htop, tn_tb_n, use_pfx), arr_t)
            else
              add_dim_line(ents, pt.call(fx, 0, htl), pt.call(fx, 0, z_top), fv, tag_dt, mat_dt, dim_lbl(tb_htop, "K.Tren", use_pfx), arr_t)
            end
          end
        end
      elsif loai_mod == 5
        rk = cfg["u11_ruou_kieu"].to_i
        cd = (rk == 2) ? 0.0 : [cfg["u12_ruou_cao_duoi"].to_f, 0.0].max
        co = (rk == 3) ? 0.0 : [cfg["u13_ruou_cao_o"].to_f, 0.0].max
        fv = is_multi ? vec.call(0, -off * 0.55, 0) : vec.call(-off * 0.65, 0, 0)
        fx = is_multi ? (rong * 0.5) : 0.0
        zc = cao_chan
        if cd > 150.0
          add_dim_line(ents, pt.call(fx, 0, zc), pt.call(fx, 0, zc + cd), fv, tag_dt, mat_dt, dim_lbl(cd, "CanhDuoi", use_pfx), arr_t)
          zc += cd
        end
        if co > 120.0
          add_dim_line(ents, pt.call(fx, 0, zc), pt.call(fx, 0, zc + co), fv, tag_dt, mat_dt, dim_lbl(co, "OCaro", use_pfx), arr_t)
          zc += co
        end
        add_dim_line(ents, pt.call(fx, 0, zc), pt.call(fx, 0, z_top), fv, tag_dt, mat_dt, dim_lbl(z_top - zc, "TrungBay", use_pfx), arr_t) if (z_top - zc) > 120.0
      elsif inf[:loai_canh] > 0
        km = cfg["n06_kieu_mo"].to_i
        pk_l = cfg["n14_pk_loai"].to_i
        has_nk = (he_tu != 2) && (km == 3 || km == 4 || km == 7 || km == 12)
        has_hf = (he_tu == 2) && (km == 9 || km == 10)
        has_p2 = (he_tu == 2) && (km == 14)
        has_fl = (he_tu == 2) && (km == 8 || km == 11)
        if has_hf || has_p2
          tl = [[cfg["n28_ty_le_hf"].to_f, 30.0].max, 70.0].min
          h_bot = [(h_canh - khe_giua) * (tl / 100.0), 80.0].max
          h_top = [h_canh - khe_giua - h_bot, 80.0].max
          fx = is_multi ? (rong * 0.5) : 0.0
          fv = is_multi ? vec.call(0, -off * 0.55, 0) : vec.call(-off * 0.65, 0, 0)
          p_bot = has_p2 ? "LatDoi.Duoi" : "HF.Duoi"
          p_top = has_p2 ? "LatDoi.Tren" : "HF.Tren"
          add_dim_line(ents, pt.call(fx, 0, z_canh), pt.call(fx, 0, z_canh + h_bot), fv, tag_dt, mat_dt, dim_lbl(h_bot, p_bot, use_pfx), arr_t)
          add_dim_line(ents, pt.call(fx, 0, z_canh + h_bot + khe_giua), pt.call(fx, 0, z_canh + h_canh), fv, tag_dt, mat_dt, dim_lbl(h_top, p_top, use_pfx), arr_t)
        elsif has_fl
          tn_n = { 2 => "HK", 3 => "HL", 4 => "HS", 5 => "HKS", 6 => "Piston" }[cfg["n26_tay_nang"].to_i] || "Lat"
          fx = is_multi ? (rong * 0.5) : 0.0
          fv = is_multi ? vec.call(0, -off * 0.55, 0) : vec.call(-off * 0.65, 0, 0)
          add_dim_line(ents, pt.call(fx, 0, z_canh), pt.call(fx, 0, z_canh + h_canh), fv, tag_dt, mat_dt, dim_lbl(h_canh, tn_n, use_pfx), arr_t)
        elsif has_nk
          nk_cnt = if km == 12 || (km == 7 && [3, 4, 5].include?(pk_l))
                     1
                   elsif km == 4 || (km == 7 && pk_l == 2)
                     3
                   else
                     2
                   end
          t1_in = cfg["n10_nk_t1"].to_f; t2_in = cfg["n11_nk_t2"].to_f
          kg_nk = khe_giua
          fx = is_multi ? (rong * 0.5) : 0.0
          fv = is_multi ? vec.call(0, -off * 0.55, 0) : vec.call(-off * 0.65, 0, 0)
          if nk_cnt == 1
            h1 = (t1_in > 20.0 && t1_in < h_canh - 80.0) ? t1_in : h_canh
            add_dim_line(ents, pt.call(fx, 0, z_canh), pt.call(fx, 0, z_canh + h1), fv, tag_dt, mat_dt, dim_lbl(h1, "NK.Don", use_pfx), arr_t)
            if h1 < h_canh - 80.0
              add_dim_line(ents, pt.call(fx, 0, z_canh + h1 + kg_nk), pt.call(fx, 0, z_canh + h_canh), fv, tag_dt, mat_dt, dim_lbl(h_canh - h1 - kg_nk, "K.Tren", use_pfx), arr_t)
            end
          else
            if nk_cnt == 2
              h1 = (t1_in > 20.0) ? t1_in : ((h_canh - kg_nk) / 2.0)
              h2 = [h_canh - h1 - kg_nk, 40.0].max
              hs = [h1, h2]
            else
              h1 = (t1_in > 20.0) ? t1_in : ((h_canh - 2.0 * kg_nk) / 3.0)
              h2 = (t2_in > 20.0) ? t2_in : ((h_canh - h1 - 2.0 * kg_nk) / 2.0)
              h3 = [h_canh - h1 - h2 - 2.0 * kg_nk, 40.0].max
              hs = [h1, h2, h3]
            end
            z_cur = z_canh
            hs.each_with_index do |hh, idx|
              add_dim_line(ents, pt.call(fx, 0, z_cur), pt.call(fx, 0, z_cur + hh), fv, tag_dt, mat_dt, dim_lbl(hh, "NK#{idx + 1}", use_pfx), arr_t)
              z_cur += hh + kg_nk
            end
          end
        else
          is_double = (km == 2 || km == 6)
          if is_double
            w_d = [(rong - khe_trai - khe_phai - khe_giua) / 2.0, 50.0].max
            zf = z_canh + h_canh * 0.18
            fv_w = (vmode == 2) ? vec.call(0, 0, -off * 0.45) : vec.call(0, -off * 0.48, 0)
            add_dim_line(ents, pt.call(khe_trai, 0, zf), pt.call(khe_trai + w_d, 0, zf), fv_w, tag_dt, mat_dt, dim_lbl(w_d, "C1", use_pfx), arr_t)
            add_dim_line(ents, pt.call(khe_trai + w_d + khe_giua, 0, zf), pt.call(rong - khe_phai, 0, zf), fv_w, tag_dt, mat_dt, dim_lbl(w_d, "C2", use_pfx), arr_t)
          end
          if !is_multi || !has_l_nb
            fv_h = vec.call(-off * 0.68, 0, 0)
            add_dim_line(ents, pt.call(0, 0, z_canh), pt.call(0, 0, z_canh + h_canh), fv_h, tag_dt, mat_dt, dim_lbl(h_canh, "Canh", use_pfx), arr_t)
            add_dim_line(ents, pt.call(0, 0, z_canh + h_canh), pt.call(0, 0, z_top), fv_h, tag_dt, mat_dt, dim_lbl(khe_tren, "Khe", use_pfx), arr_t) if khe_tren >= 12.0
          end
        end
      end
    end

    if opts["cutouts"] && !inf[:holes].empty?
      kc_m     = inf[:ket_cau].to_i
      dtrum_m  = (kc_m >= 4)
      nockin_m = (he_tu == 2 || he_tu == 3 || inf[:so_xa].to_i == 3)
      sauhoi_m = [2, 5, 7].include?(kc_m) ? (sauthung - day_van) : sauthung
      day_x0_m = dtrum_m ? 0.0 : day_van
      day_lx_m = dtrum_m ? rong : (rong - 2.0 * day_van)
      day_ly_m = (kc_m == 7) ? sauthung : sauhoi_m
      noc_ly_m = (kc_m == 7) ? sauthung : sauhoi_m
      hx_m     = [2, 5, 7].include?(kc_m) ? 0.0 : day_van
      hlx_m    = [2, 5, 7].include?(kc_m) ? rong : (rong - 2.0 * day_van)
      hy_m     = (kc_m == 3) ? (saupb - 15.0 - day_van) : (saupb - day_van)
      hz_m     = [2, 5].include?(kc_m) ? cao_chan : (cao_chan + day_van)
      hlz_m    = [z_top - hz_m - ((nockin_m && ![2, 5].include?(kc_m)) ? day_van : 0.0), 40.0].max
      c_meta = {
        rong: rong, saupb: saupb, day_van: day_van,
        y0_thung: y0_thung, y_back_carc: y0_thung + sauhoi_m, y_hau_in: hy_m, has_hau: (kc_m != 6),
        z_in0: cao_chan + day_van, z_in1: (nockin_m ? (z_top - day_van) : z_top), cao_chan: cao_chan, z_top: z_top,
        day_x0: day_x0_m, day_x1: day_x0_m + day_lx_m, day_y0: y0_thung, day_y1: y0_thung + day_ly_m,
        noc_x0: day_x0_m, noc_x1: day_x0_m + day_lx_m, noc_y0: y0_thung, noc_y1: y0_thung + noc_ly_m,
        hau_x0: hx_m, hau_x1: hx_m + hlx_m, hau_z0: hz_m, hau_z1: hz_m + hlz_m,
        hoi_y0: y0_thung, hoi_y1: y0_thung + sauhoi_m,
        hoi_z0: cao_chan + (dtrum_m ? day_van : 0.0), hoi_z1: z_top - ((dtrum_m && nockin_m) ? day_van : 0.0)
      }
      regs = infer_notch_regions(inf[:holes], c_meta)
      regs.each do |r|
        kw = r[:x1] - r[:x0]
        kd = r[:y1] - r[:y0]
        if r[:fb] == :rear
          add_dim_line(ents, pt.call(0.0, saupb, z_top), pt.call(r[:x0], saupb, z_top), vec.call(0, off * 0.9, 0), tag_dt, mat_dt, dim_lbl(r[:x0], "KhauX", use_pfx), arr_t) if r[:side] == :mid && r[:x0] > 10.0
          add_dim_line(ents, pt.call(r[:x0], saupb, z_top), pt.call(r[:x1], saupb, z_top), vec.call(0, off * 0.5, 0), tag_dt, mat_dt, dim_lbl(kw, "KhauR", use_pfx), arr_t)
          sx_e = (r[:side] == :right) ? rong : 0.0
          sv_e = (r[:side] == :right) ? vec.call(off * 0.5, 0, 0) : vec.call(-off * 0.5, 0, 0)
          add_dim_line(ents, pt.call(sx_e, r[:y0], z_top), pt.call(sx_e, saupb, z_top), sv_e, tag_dt, mat_dt, dim_lbl(kd, "KhauS", use_pfx), arr_t)
          if r[:vpos] == :top
            add_dim_line(ents, pt.call(sx_e, saupb, r[:z0]), pt.call(sx_e, saupb, z_top), vec.call(0, off * 0.5, 0), tag_dt, mat_dt, dim_lbl(z_top - r[:z0], "KhauC", use_pfx), arr_t)
          elsif r[:vpos] == :bot
            add_dim_line(ents, pt.call(sx_e, saupb, cao_chan), pt.call(sx_e, saupb, r[:z1]), vec.call(0, off * 0.5, 0), tag_dt, mat_dt, dim_lbl(r[:z1] - cao_chan, "KhauC", use_pfx), arr_t)
          end
        end
      end

      inf[:holes].each do |h|
        next if h["hinh"].to_s == "notch"
        vt = h["vt"].to_s
        hx = h["x"].to_f; hy = h["y"].to_f
        if vt == "hau"
          if h["hinh"].to_s == "circle"
            d = [h["d"].to_f, 12.0].max
            add_dim_line(ents, pt.call(hx_m + hx - d * 0.5, saupb, hz_m + hy), pt.call(hx_m + hx + d * 0.5, saupb, hz_m + hy), vec.call(0, off * 0.4, 0), tag_dt, mat_dt, "Phi #{fmt_mm(d)}", arr_t)
          else
            hw = [h["w"].to_f, 15.0].max; hh = [h["h"].to_f, 15.0].max
            add_dim_line(ents, pt.call(hx_m + hx, saupb, hz_m + hy), pt.call(hx_m + hx + hw, saupb, hz_m + hy), vec.call(0, off * 0.4, 0), tag_dt, mat_dt, "#{fmt_mm(hw)}x#{fmt_mm(hh)}", arr_t)
          end
        elsif vt == "day" || vt == "noc"
          z_p = (vt == "day") ? cao_chan : z_top
          ov  = (vt == "day") ? vec.call(0, 0, -off * 0.35) : vec.call(0, 0, off * 0.4)
          if h["hinh"].to_s == "circle"
            d = [h["d"].to_f, 12.0].max
            add_dim_line(ents, pt.call(day_x0_m + hx - d * 0.5, y0_thung + hy, z_p), pt.call(day_x0_m + hx + d * 0.5, y0_thung + hy, z_p), ov, tag_dt, mat_dt, "Phi #{fmt_mm(d)}", arr_t)
          else
            hw = [h["w"].to_f, 15.0].max; hh = [h["h"].to_f, 15.0].max
            add_dim_line(ents, pt.call(day_x0_m + hx, y0_thung + hy, z_p), pt.call(day_x0_m + hx + hw, y0_thung + hy, z_p), ov, tag_dt, mat_dt, "#{fmt_mm(hw)}x#{fmt_mm(hh)}", arr_t)
          end
        end
      end
    end

    if opts["labels"]
      lc_lbl = case inf[:loai_canh]
               when 0 then "Khong canh"
               when 3 then "Canh kinh 20"
               when 4 then "Canh kinh 53"
               when 8 then "Kinh bo vien"
               when 1, 2 then "Canh go CN"
               else "Canh go TN"
               end
      txt = "#{inf[:name]}\n#{fmt_mm(rong)}x#{fmt_mm(saupb)}x#{fmt_mm(cao)} | #{lc_lbl}"
      z_txt = is_wall ? (cao * 0.55) : (cao_chan + (z_top - cao_chan) * 0.55)
      add_dim_text(ents, txt, pt.call(rong * 0.5, 0.0, z_txt), vec.call(0, -off * 0.42, 40.0), tag_dt, mat_dt)
    end

    grp
  end

  def dim_overall_totals(model, infos, opts, include_chain = false)
    return nil if infos.nil? || infos.empty?
    tags     = ensure_tags(model)
    tag_tot  = tags["10_Dim_Tong"]
    tag_dt   = tags["10_Dim_Chi_Tiet"]
    mat_tot  = ensure_hex_mat(model, "NB_DimTotal", opts["color_total"], 1.0, "#DC2626")
    mat_dt   = ensure_hex_mat(model, "NB_DimDetail", opts["color_detail"], 1.0, "#0284C7")
    arr_t    = opts["arrow_type"].to_i
    use_pfx  = !!opts["prefix"]
    vmode    = opts["view_mode"].to_i
    off      = [[opts["offset_mm"].to_f, 40.0].max, 450.0].min
    off_tot  = [[opts["total_offset"].to_f, 60.0].max, 500.0].min

    grp = model.active_entities.add_group
    grp.name  = "NB_Dim_Tong_He_Bep"
    grp.layer = tag_tot
    grp.set_attribute(DICT_DIM, "kind", "total_dim")
    ents = grp.entities

    runs = group_cabinets_into_runs(infos)
    sys_names = { 1 => "DUOI", 2 => "TREO", 3 => "DUNG" }

    runs.each do |r|
      is_wall = (r[:he_tu] == 2)
      s_lbl   = sys_names[r[:he_tu]] || "TU"
      d_t1    = off
      d_t2    = off + off_tot

      if r[:along_x]
        y_ref = (r[:facing] == :front_y) ? r[:ymin] : r[:ymax]
        y_dir = (r[:facing] == :front_y) ? -1.0 : 1.0
        z_ref = is_wall ? r[:zmax] : r[:zmin]

        ov1 = case vmode
              when 2 then Geom::Vector3d.new(0, 0, (is_wall ? d_t1 : -d_t1).mm)
              when 3 then Geom::Vector3d.new(0, (y_dir * d_t1).mm, 0)
              else        is_wall ? Geom::Vector3d.new(0, (y_dir * d_t1 * 0.55).mm, (d_t1 * 0.75).mm) : Geom::Vector3d.new(0, (y_dir * d_t1).mm, 0)
              end
        ov2 = case vmode
              when 2 then Geom::Vector3d.new(0, 0, (is_wall ? d_t2 : -d_t2).mm)
              when 3 then Geom::Vector3d.new(0, (y_dir * d_t2).mm, 0)
              else        is_wall ? Geom::Vector3d.new(0, (y_dir * d_t2 * 0.55).mm, (d_t2 * 0.85).mm) : Geom::Vector3d.new(0, (y_dir * d_t2).mm, 0)
              end

        if include_chain
          r[:cabs].each do |c|
            add_dim_line(ents, Geom::Point3d.new(c[:xmin].mm, y_ref.mm, z_ref.mm), Geom::Point3d.new(c[:xmax].mm, y_ref.mm, z_ref.mm), ov1, tag_dt, mat_dt, dim_lbl(c[:xmax] - c[:xmin], "R", use_pfx), arr_t)
          end
        end
        if r[:cabs].size >= 2 || runs.size >= 2
          add_dim_line(ents, Geom::Point3d.new(r[:xmin].mm, y_ref.mm, z_ref.mm), Geom::Point3d.new(r[:xmax].mm, y_ref.mm, z_ref.mm), ov2, tag_tot, mat_tot, dim_lbl(r[:span], "TONG #{s_lbl}", use_pfx), arr_t)
        end
      else
        x_ref = (r[:facing] == :left_x) ? r[:xmin] : r[:xmax]
        x_dir = (r[:facing] == :left_x) ? -1.0 : 1.0
        z_ref = is_wall ? r[:zmax] : r[:zmin]

        ov1 = (vmode == 2) ? Geom::Vector3d.new(0, 0, (is_wall ? d_t1 : -d_t1).mm) : Geom::Vector3d.new((x_dir * d_t1).mm, 0, 0)
        ov2 = (vmode == 2) ? Geom::Vector3d.new(0, 0, (is_wall ? d_t2 : -d_t2).mm) : Geom::Vector3d.new((x_dir * d_t2).mm, 0, 0)

        if include_chain
          r[:cabs].each do |c|
            add_dim_line(ents, Geom::Point3d.new(x_ref.mm, c[:ymin].mm, z_ref.mm), Geom::Point3d.new(x_ref.mm, c[:ymax].mm, z_ref.mm), ov1, tag_dt, mat_dt, dim_lbl(c[:ymax] - c[:ymin], "R", use_pfx), arr_t)
          end
        end
        if r[:cabs].size >= 2 || runs.size >= 2
          add_dim_line(ents, Geom::Point3d.new(x_ref.mm, r[:ymin].mm, z_ref.mm), Geom::Point3d.new(x_ref.mm, r[:ymax].mm, z_ref.mm), ov2, tag_tot, mat_tot, dim_lbl(r[:span], "TONG #{s_lbl}", use_pfx), arr_t)
        end
      end
    end

    gxmin = infos.map { |c| c[:xmin] }.min
    gxmax = infos.map { |c| c[:xmax] }.max
    gymin = infos.map { |c| c[:ymin] }.min
    gymax = infos.map { |c| c[:ymax] }.max
    gzmin = infos.map { |c| c[:zmin] }.min
    gzmax = infos.map { |c| c[:zmax] }.max

    max_run_x = runs.select { |r| r[:along_x] }.map { |r| r[:span] }.max || 0.0
    need_glob_x = (infos.size >= 2) && ((gxmax - gxmin - max_run_x).abs > 10.0 || runs.size >= 2)
    if need_glob_x
      gx_off = (vmode == 2) ? Geom::Vector3d.new(0, 0, -(off + 2.0 * off_tot).mm) : Geom::Vector3d.new(0, -(off + 2.0 * off_tot).mm, 0)
      add_dim_line(ents, Geom::Point3d.new(gxmin.mm, gymin.mm, gzmin.mm), Geom::Point3d.new(gxmax.mm, gymin.mm, gzmin.mm), gx_off, tag_tot, mat_tot, dim_lbl(gxmax - gxmin, "TONG BEP X", use_pfx), arr_t)
    end

    if (gymax - gymin) > 680.0 || runs.any? { |r| !r[:along_x] }
      gy_off = Geom::Vector3d.new(-(off + 1.8 * off_tot).mm, 0, 0)
      add_dim_line(ents, Geom::Point3d.new(gxmin.mm, gymin.mm, gzmin.mm), Geom::Point3d.new(gxmin.mm, gymax.mm, gzmin.mm), gy_off, tag_tot, mat_tot, dim_lbl(gymax - gymin, "TONG BEP Y", use_pfx), arr_t)
    end

    bases = infos.select { |c| c[:he_tu] == 1 }
    walls = infos.select { |c| c[:he_tu] == 2 }
    if infos.size >= 2 || (!bases.empty? && !walls.empty?)
      x_el = gxmax
      y_el = gymin
      v_el1 = Geom::Vector3d.new((off * 1.65 + off_tot * 0.6).mm, 0, 0)
      v_el2 = Geom::Vector3d.new((off * 1.65 + off_tot * 1.45).mm, 0, 0)

      if !bases.empty? && !walls.empty?
        zb_top = bases.map { |c| c[:zmax] }.max
        zw_bot = walls.map { |c| c[:zmin] }.min
        zw_top = walls.map { |c| c[:zmax] }.max
        add_dim_line(ents, Geom::Point3d.new(x_el.mm, y_el.mm, gzmin.mm), Geom::Point3d.new(x_el.mm, y_el.mm, zb_top.mm), v_el1, tag_tot, mat_tot, dim_lbl(zb_top - gzmin, "TuDuoi", use_pfx), arr_t)
        if (zw_bot - zb_top) > 20.0
          add_dim_line(ents, Geom::Point3d.new(x_el.mm, y_el.mm, zb_top.mm), Geom::Point3d.new(x_el.mm, y_el.mm, zw_bot.mm), v_el1, tag_tot, mat_tot, dim_lbl(zw_bot - zb_top, "KinhBep", use_pfx), arr_t)
        end
        add_dim_line(ents, Geom::Point3d.new(x_el.mm, y_el.mm, zw_bot.mm), Geom::Point3d.new(x_el.mm, y_el.mm, zw_top.mm), v_el1, tag_tot, mat_tot, dim_lbl(zw_top - zw_bot, "TuTreo", use_pfx), arr_t)
      end
      add_dim_line(ents, Geom::Point3d.new(x_el.mm, y_el.mm, gzmin.mm), Geom::Point3d.new(x_el.mm, y_el.mm, gzmax.mm), v_el2, tag_tot, mat_tot, dim_lbl(gzmax - gzmin, "TONG CAO", use_pfx), arr_t)
    end

    grp
  end

  def run_dim_command(mode, opts_in = nil)
    model = Sketchup.active_model
    return { ok: false, msg: "Khong tim thay model SketchUp!" } unless model

    opts = load_dim_opts.merge(opts_in.is_a?(Hash) ? opts_in : {})
    save_dim_opts(opts)

    cabs = (mode == "selected") ? selected_nb_cabinets(model) : all_nb_cabinets(model)
    if cabs.empty?
      return { ok: false, msg: (mode == "selected" ? "Chua chon khoang tu NB nao!" : "Khong co khoang tu NB nao tren ban ve!") }
    end

    model.start_operation("NB Dim Tu Pro (#{mode})", true)
    begin
      infos = cabs.map { |c| analyze_cabinet_for_dim(c) }
      runs  = group_cabinets_into_runs(infos)

      nb_map = {}
      runs.each do |r|
        r[:cabs].each_with_index do |c, i|
          l_nb = (i > 0) ? r[:cabs][i - 1] : nil
          r_nb = (i < r[:cabs].size - 1) ? r[:cabs][i + 1] : nil
          touch_l = l_nb && ((r[:along_x] ? (c[:xmin] - l_nb[:xmax]).abs : (c[:ymin] - l_nb[:ymax]).abs) < 40.0)
          touch_r = r_nb && ((r[:along_x] ? (r_nb[:xmin] - c[:xmax]).abs : (r_nb[:ymin] - c[:ymax]).abs) < 40.0)
          same_d  = touch_r && ((r_nb[:saupb] - c[:saupb]).abs < 5.0)
          nb_map[c[:uid]] = { is_multi: (infos.size >= 2), has_left_neighbor: touch_l, has_right_neighbor: touch_r, same_depth_neighbor: same_d }
        end
      end

      if mode == "totals_only"
        clear_dim_groups(model, "total")
        dim_overall_totals(model, infos, opts, true)
        msg = "Da Dim Tong cho #{infos.size} tu (#{runs.size} day)!"
      else
        clear_dim_groups(model, (mode == "all" ? "all" : "selected"), cabs)
        infos.each do |inf|
          dim_single_cabinet(model, inf, opts, nb_map[inf[:uid]] || {})
        end
        if opts["totals"] && (mode == "all" || infos.size >= 2)
          dim_overall_totals(model, infos, opts, false)
        end
        msg = (mode == "all") ? "Da quet & Dim #{infos.size} tu + Dim Tong!" : "Da Dim #{infos.size} tu dang chon!"
      end
      model.commit_operation
      { ok: true, msg: msg, count: infos.size }
    rescue => e
      model.abort_operation rescue nil
      { ok: false, msg: "Loi Dim: #{e.message}" }
    end
  end

  def build_dim_summary_payload(status_msg = nil)
    model = Sketchup.active_model
    return { "total_count" => 0, "selected_count" => 0 } unless model
    all_c = all_nb_cabinets(model)
    sel_c = selected_nb_cabinets(model)
    infos = all_c.map { |c| analyze_cabinet_for_dim(c) }
    runs  = group_cabinets_into_runs(infos)

    dim_grps = model.active_entities.grep(Sketchup::Group).count { |g| g.valid? && g.get_attribute(DICT_DIM, "kind") }
    lay_dt   = model.layers["10_Dim_Chi_Tiet"]
    lay_tot  = model.layers["10_Dim_Tong"]

    bx = infos.empty? ? 0 : (infos.map { |c| c[:xmax] }.max - infos.map { |c| c[:xmin] }.min).round
    by = infos.empty? ? 0 : (infos.map { |c| c[:ymax] }.max - infos.map { |c| c[:ymin] }.min).round
    bz = infos.empty? ? 0 : (infos.map { |c| c[:zmax] }.max - infos.map { |c| c[:zmin] }.min).round

    bases = infos.select { |c| c[:he_tu] == 1 }
    walls = infos.select { |c| c[:he_tu] == 2 }
    talls = infos.select { |c| c[:he_tu] == 3 }
    gap_bw = (!bases.empty? && !walls.empty?) ? (walls.map { |c| c[:zmin] }.min - bases.map { |c| c[:zmax] }.max).round : 0

    sys_vn = { 1 => "Duoi", 2 => "Treo", 3 => "Dung" }
    runs_desc = runs.map do |r|
      ax = r[:along_x] ? "X" : "Y"
      "Day #{sys_vn[r[:he_tu]]} #{ax}: #{r[:cabs].size} tu (#{r[:span].round}mm)"
    end

    {
      "selected_count" => sel_c.size,
      "selected_name"  => (sel_c.size == 1 ? read_params(sel_c.first)["a01_ten_module"].to_s : ""),
      "total_count"    => all_c.size,
      "base_count"     => bases.size,
      "wall_count"     => walls.size,
      "tall_count"     => talls.size,
      "dim_groups"     => dim_grps,
      "bbox_x"         => bx,
      "bbox_y"         => by,
      "bbox_z"         => bz,
      "gap_bw"         => gap_bw,
      "runs_desc"      => runs_desc,
      "detail_visible" => (lay_dt ? lay_dt.visible? : true),
      "total_visible"  => (lay_tot ? lay_tot.visible? : true),
      "opts"           => load_dim_opts,
      "status"         => (status_msg || "San sang (#{all_c.size} tu)")
    }
  end

  def push_selection_to_dim_studio(status_msg = nil)
    return unless @dim_dialog && @dim_dialog.visible?
    json = JSON.generate(build_dim_summary_payload(status_msg))
    @dim_dialog.execute_script("loadDimSummary(#{json});")
  end

  def show_dim_studio
    if respond_to?(:ensure_feature_access!)
      return unless ensure_feature_access!("export_files", "NB Dim Tủ Pro & Dim Tổng") { show_dim_studio }
    end
    if @dim_dialog && @dim_dialog.visible?
      @dim_dialog.bring_to_front
      push_selection_to_dim_studio
      return
    end

    html_path = File.join(plugin_dir, "dim_studio.html")
    unless File.exist?(html_path)
      UI.messagebox("Chua tim thay file dim_studio.html trong #{plugin_dir}!\nHay cap nhat day du goi V#{VERSION}.")
      return
    end

    @dim_dialog = UI::HtmlDialog.new(
      dialog_title: "NB Dim Tu Pro & Dim Tong (V#{VERSION})",
      preferences_key: "NB_TuBep_Pro_V48.0_DimStudio",
      scrollable: false,
      resizable: true,
      width: 430,
      height: 700,
      min_width: 380,
      min_height: 540,
      left: 520,
      top: 70,
      style: UI::HtmlDialog::STYLE_DIALOG
    )
    @dim_dialog.set_file(html_path)

    @dim_dialog.add_action_callback("sync_dim") do |_ctx|
      push_selection_to_dim_studio("Da quet lai ban ve")
    end

    @dim_dialog.add_action_callback("run_dim") do |_ctx, json_str|
      data = JSON.parse(json_str.to_s) rescue {}
      res = run_dim_command(data["mode"].to_s, data["opts"])
      push_selection_to_dim_studio(res[:msg])
      @dim_dialog.execute_script("setStatus(#{JSON.generate(res[:msg])}, #{res[:ok] ? 'true' : 'false'});")
    end

    @dim_dialog.add_action_callback("clear_dims") do |_ctx, scope|
      model = Sketchup.active_model
      if model
        model.start_operation("NB Xoa Dim", true)
        n = clear_dim_groups(model, scope.to_s, selected_nb_cabinets(model))
        model.commit_operation
        push_selection_to_dim_studio("Da xoa #{n} nhom Dim")
      end
    end

    @dim_dialog.add_action_callback("toggle_dim_layer") do |_ctx, which|
      model = Sketchup.active_model
      if model
        tags = ensure_tags(model)
        lay = (which.to_s == "total") ? tags["10_Dim_Tong"] : tags["10_Dim_Chi_Tiet"]
        lay.visible = !lay.visible? if lay
        push_selection_to_dim_studio(lay.visible? ? "Da hien #{lay.name}" : "Da an #{lay.name}")
      end
    end

    @dim_dialog.add_action_callback("open_main_panel") { |_ctx| show_panel }
    @dim_dialog.add_action_callback("open_cutout_studio") { |_ctx| show_cutout_studio }
    @dim_dialog.add_action_callback("open_drawing_studio") { |_ctx| show_drawing_studio }

    @dim_dialog.show
    attach_observers
  end

  class SelObserver < Sketchup::SelectionObserver
    def onSelectionBulkChange(_sel)
      if (inst = NB_TuBep_Pro.selected_cabinet)
        NB_TuBep_Pro.sync_scale_if_needed(inst)
      elsif (ext = NB_TuBep_Pro.selected_extra)
        NB_TuBep_Pro.sync_extra_scale_if_needed(ext)
      end
      NB_TuBep_Pro.push_selection_to_panel
      NB_TuBep_Pro.push_selection_to_dim_studio
    end
    def onSelectionCleared(_sel)
      NB_TuBep_Pro.push_selection_to_panel
      NB_TuBep_Pro.push_selection_to_dim_studio
    end
  end

  def schedule_model_sync(model = Sketchup.active_model)
    return if @rebuilding || @syncing_scale || @syncing_conn || @sync_timer_active
    @sync_timer_active = true
    UI.start_timer(0.05, false) do
      @sync_timer_active = false
      next if !model || @rebuilding || @syncing_scale || @syncing_conn
      did_scale = false
      @syncing_scale = true
      begin
        model.active_entities.grep(Sketchup::ComponentInstance).each do |c|
          if is_nb_cabinet?(c)
            did_scale = true if sync_scale_if_needed(c, true)
          elsif is_nb_extra?(c)
            did_scale = true if sync_extra_scale_if_needed(c)
          end
        end
      ensure
        @syncing_scale = false
      end
      did_conn = sync_neighbor_connector_holes(model, true)
      if did_scale || (did_conn && did_conn > 0)
        push_selection_to_panel
        push_selection_to_cutout_studio if @cutout_dialog && @cutout_dialog.visible?
        push_selection_to_dim_studio if @dim_dialog && @dim_dialog.visible?
      end
    end
  end

  class NBModelObserver < Sketchup::ModelObserver
    def onTransactionCommit(model)
      NB_TuBep_Pro.schedule_model_sync(model)
    end
  end

  class ScaleSyncObserver < Sketchup::ToolsObserver
    def onToolStateChanged(_tools, tool_name, tool_id, tool_state)
      if (tool_name == "ScaleTool" || tool_id == 21236) && tool_state == 0
        NB_TuBep_Pro.schedule_model_sync(Sketchup.active_model)
      end
    end
    def onActiveToolChanged(_tools, _tool_name, _tool_id)
      NB_TuBep_Pro.schedule_model_sync(Sketchup.active_model)
    end
  end

  class AppSyncObserver < Sketchup::AppObserver
    def onNewModel(model);  NB_TuBep_Pro.attach_observers(model); end
    def onOpenModel(model); NB_TuBep_Pro.attach_observers(model); end
  end

  def attach_observers(model = Sketchup.active_model)
    return unless model
    @sel_obs   ||= SelObserver.new
    @tools_obs ||= ScaleSyncObserver.new
    @model_obs ||= NBModelObserver.new
    @app_obs   ||= AppSyncObserver.new
    model.selection.remove_observer(@sel_obs) rescue nil
    model.selection.add_observer(@sel_obs) rescue nil
    model.tools.remove_observer(@tools_obs) rescue nil
    model.tools.add_observer(@tools_obs) rescue nil
    model.remove_observer(@model_obs) rescue nil
    model.add_observer(@model_obs) rescue nil
    Sketchup.remove_observer(@app_obs) rescue nil
    Sketchup.add_observer(@app_obs) rescue nil
  end

  def register_ui
    return if @ui_registered
    @ui_registered = true

    cmd_panel = UI::Command.new("Bang Dieu Khien Tu Bep NB") { show_panel }
    cmd_panel.tooltip = "Mo Bang Dieu Khien Tu Bep NB Pro V#{VERSION}"
    cmd_panel.status_bar_text = "Mo bang dieu chinh thong so rieng cho module Tu Bep NB."
    icon_p = File.join(__dir__, "icon_panel.png")
    if File.exist?(icon_p)
      cmd_panel.small_icon = icon_p
      cmd_panel.large_icon = icon_p
    end

    cmd_new = UI::Command.new("Tao Tu Bep NB Moi") do
      if respond_to?(:ensure_feature_access!)
        next unless ensure_feature_access!("cad_draw", "Tạo Tủ Bếp NB Mới") do
          cur2 = selected_cabinet
          off_x2 = cur2 ? (cur2.bounds.max.x.to_mm + 50.0) : 0.0
          create_cabinet(off_x2)
          show_panel
        end
      end
      cur = selected_cabinet
      off_x = cur ? (cur.bounds.max.x.to_mm + 50.0) : 0.0
      create_cabinet(off_x)
      show_panel
    end
    cmd_new.tooltip = "Tao khoang Tu Bep NB Pro V#{VERSION} moi"
    cmd_new.status_bar_text = "Tao 1 module Tu Bep NB moi tai goc toa do hoac ke ben tu dang chon."
    icon_n = File.join(__dir__, "icon_new.png")
    if File.exist?(icon_n)
      cmd_new.small_icon = icon_n
      cmd_new.large_icon = icon_n
    end

    cmd_cutout = UI::Command.new("Khoet Tu & Dinh Vi Lo NB") { show_cutout_studio }
    cmd_cutout.tooltip = "Mo Giao Dien Khoet Tu & Dinh Vi Lo Ky Thuat Da Hang Muc (V#{VERSION})"
    cmd_cutout.status_bar_text = "Khoet lo ky thuat & cat hop gen / cot / dam da hang muc 2D/3D cho tu dang chon."
    icon_c = File.join(plugin_dir, "icon_cutout.png")
    unless File.exist?(icon_c)
      begin
        require 'base64'
        File.binwrite(icon_c, Base64.decode64(ICON_CUTOUT_FALLBACK_B64))
      rescue
      end
    end
    if File.exist?(icon_c)
      cmd_cutout.small_icon = icon_c
      cmd_cutout.large_icon = icon_c
    end

    cmd_extra = UI::Command.new("Ve Tam Op / Hoi / Phao Roi NB") { show_extra_studio }
    cmd_extra.tooltip = "Mo Giao Dien Rieng Ve Tam Op / Hoi / Phao Roi (NB V#{VERSION})"
    cmd_extra.status_bar_text = "Tao va dieu chinh Tam op, Tam hoi roi, Kinh op bep, Phao roi doc lap voi bang thong so tu."
    icon_e = File.join(plugin_dir, "icon_extra.png")
    unless File.exist?(icon_e)
      begin
        require 'base64'
        File.binwrite(icon_e, Base64.decode64(ICON_EXTRA_FALLBACK_B64))
      rescue
      end
    end
    if File.exist?(icon_e)
      cmd_extra.small_icon = icon_e
      cmd_extra.large_icon = icon_e
    end

    cmd_dim = UI::Command.new("Dim Tu & Dim Tong NB Pro") { show_dim_studio }
    cmd_dim.tooltip = "Mo Ung Dung Rieng Dim Tu & Dim Tong Toan He Bep (NB V#{VERSION})"
    cmd_dim.status_bar_text = "Dim chi tiet day du thong so tu (W/D/H/Chan/Canh/Khau) va Quet toan bo + Dim tong."
    icon_d = File.join(plugin_dir, "icon_dim.png")
    unless File.exist?(icon_d)
      begin
        require 'base64'
        File.binwrite(icon_d, Base64.decode64(ICON_DIM_FALLBACK_B64))
      rescue
      end
    end
    if File.exist?(icon_d)
      cmd_dim.small_icon = icon_d
      cmd_dim.large_icon = icon_d
    end

    cmd_drawing2d = UI::Command.new("Xuat Ban Ve Ky Thuat 2D (CAD NB)") { show_drawing_studio }
    cmd_drawing2d.tooltip = "Chieu 3D->2D & Xuat Ban Ve Ky Thuat chuan CAD 2D NB (PDF / DXF / BOM — V#{VERSION})"
    cmd_drawing2d.status_bar_text = "Chieu thuc 3D->2D hoac chup Camera SketchUp giu nguyen ket cau thung/canh + net dut chieu mo canh, xuat PDF/DXF/CSV."
    icon_2d = File.join(plugin_dir, "icon_drawing2d.png")
    unless File.exist?(icon_2d)
      begin
        require 'base64'
        File.binwrite(icon_2d, Base64.decode64(ICON_DRAWING2D_FALLBACK_B64))
      rescue
      end
    end
    if File.exist?(icon_2d)
      cmd_drawing2d.small_icon = icon_2d
      cmd_drawing2d.large_icon = icon_2d
    end

    cmd_auth = UI::Command.new("Tai Khoan & Dong Bo Google Sheet NB") { show_login_dialog if respond_to?(:show_login_dialog) }
    cmd_auth.tooltip = "Dang nhap Tai khoan & Dong bo 2 chieu Google Sheet Ban quyen (V#{VERSION})"
    cmd_auth.status_bar_text = "Dang nhap tai khoan/mat khau, dong bo Ma tran phan quyen LV1-LV4 & quan tri Google Sheet."
    icon_a = File.join(plugin_dir, "icon_auth.png")
    unless File.exist?(icon_a)
      begin
        require 'base64'
        File.binwrite(icon_a, Base64.decode64(ICON_AUTH_FALLBACK_B64))
      rescue
      end
    end
    if File.exist?(icon_a)
      cmd_auth.small_icon = icon_a
      cmd_auth.large_icon = icon_a
    end

    cmd_plan_builder = UI::Command.new("Dung Mat Bang & Mat Dung -> 3D (NB Plan Builder)") { show_plan_builder_studio if respond_to?(:show_plan_builder_studio) }
    cmd_plan_builder.tooltip = "Nhap thong so Mat bang & Mat dung (Hatch vat lieu, Cua di/Cua so, Tu bep) -> Tu dong dung Model 3D (V#{VERSION})"
    cmd_plan_builder.status_bar_text = "Dung Mat bang (Hatch gach/be tong/thach cao + Cua 1 canh/2 canh/lua/so) & Mat dung -> tu dong sinh toan bo Model 3D SketchUp."
    icon_pb = File.join(plugin_dir, "icon_plan_builder.png")
    unless File.exist?(icon_pb)
      begin
        require 'base64'
        File.binwrite(icon_pb, Base64.decode64(ICON_PLAN_BUILDER_FALLBACK_B64))
      rescue
      end
    end
    if File.exist?(icon_pb)
      cmd_plan_builder.small_icon = icon_pb
      cmd_plan_builder.large_icon = icon_pb
    end

    tb = UI::Toolbar.new("NB Tu Bep Pro")
    tb.add_item(cmd_plan_builder)
    tb.add_item(cmd_new)
    tb.add_item(cmd_panel)
    tb.add_item(cmd_cutout)
    tb.add_item(cmd_extra)
    tb.add_item(cmd_dim)
    tb.add_item(cmd_drawing2d)
    tb.add_item(cmd_auth)
    tb.restore

    cmd_upd = UI::Command.new("Kiem tra cap nhat Online (GitHub)") do
      show_panel
      UI.start_timer(0.25, false) do
        @dialog.execute_script("openUpdateModal(true);") if @dialog && @dialog.visible?
      end
    end
    cmd_upd.tooltip = "Kiem tra va tu dong cap nhat NB Tu Bep Pro tu GitHub"

    sub = UI.menu("Extensions").add_submenu("NB Tu Bep Pro")
    sub.add_item(cmd_auth)
    sub.add_separator
    sub.add_item(cmd_plan_builder)
    sub.add_item(cmd_panel)
    sub.add_item(cmd_cutout)
    sub.add_item(cmd_extra)
    sub.add_item(cmd_dim)
    sub.add_item(cmd_drawing2d)
    sub.add_item(cmd_new)
    sub.add_separator
    cmd_conn = UI::Command.new("Dong bo Lo Lien Ket Tu (4xD5.5mm)") { n = sync_neighbor_connector_holes(Sketchup.active_model, false); UI.messagebox("Da cap nhat lo lien ket Phi 5.5mm cho #{n} khoang tu chung he dung sat nhau.") }
    sub.add_item(cmd_conn)
    sub.add_item(cmd_upd)

    if updater_config["auto_check"] && !updater_config["repo"].empty?
      UI.start_timer(2.5, false) { check_github_update(true) }
    end

    UI.add_context_menu_handler do |menu|
      menu.add_item("Dieu chinh thong so tu (NB Tu Bep Pro)") { show_panel } if selected_cabinet
      menu.add_item("Khoet tu & Dinh vi lo ky thuat (NB)") { show_cutout_studio } if selected_cabinet
      menu.add_item("Dim tu & Dim tong (NB Dim Studio)") { show_dim_studio } if selected_cabinet
      menu.add_item("Xuat Ban Ve Ky Thuat 2D (CAD 2D NB)") { show_drawing_studio } if selected_cabinet || !all_nb_cabinets.empty?
      menu.add_item("Dung Mat Bang & Mat Dung -> 3D (NB Plan Builder)") { show_plan_builder_studio if respond_to?(:show_plan_builder_studio) }
      menu.add_item("Dieu chinh Tam Op / Hoi / Phao roi (NB)") { show_extra_studio } if selected_extra
    end

    attach_observers
  end
end

begin
  hw_file = File.join(__dir__, "hardware_drawer_cnc.rb")
  require_relative "hardware_drawer_cnc" if File.exist?(hw_file)
rescue => e
  puts "[NB Tu Bep Pro] Khong the nap hardware_drawer_cnc.rb: #{e.message}"
end

begin
  pb_file = File.join(__dir__, "plan_builder_3d.rb")
  require_relative "plan_builder_3d" if File.exist?(pb_file)
rescue => e
  puts "[NB Tu Bep Pro] Khong the nap plan_builder_3d.rb: #{e.message}"
end

begin
  d2d_file = File.join(__dir__, "drawing_2d_nb.rb")
  require_relative "drawing_2d_nb" if File.exist?(d2d_file)
rescue => e
  puts "[NB Tu Bep Pro] Khong the nap drawing_2d_nb.rb: #{e.message}"
end

begin
  auth_file = File.join(__dir__, "auth_sync.rb")
  require_relative "auth_sync" if File.exist?(auth_file)
rescue => e
  puts "[NB Tu Bep Pro] Khong the nap auth_sync.rb: #{e.message}"
end

unless file_loaded?(__FILE__)
  NB_TuBep_Pro.register_ui
  file_loaded(__FILE__)
end
