bool temPermissao(Map<String, dynamic>? permissoes, String path) {
  if (permissoes == null) return false;

  dynamic atual = permissoes;

  for (final parte in path.split('.')) {
    if (atual is Map<String, dynamic>) {
      atual = atual[parte];
    } else {
      return false;
    }
  }

  return atual == true;
}
