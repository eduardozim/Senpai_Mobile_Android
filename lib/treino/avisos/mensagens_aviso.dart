/// Mensagens dos avisos de treino (D-049). Tom de incentivo: sem bronca por
/// falta e sem pressão para treinar com dor. `{treino}` é o nome da ficha.
enum TipoAviso { academia, keiko, academiaEKeiko, shiai, exame, seminario }

typedef MensagemAviso = ({String titulo, String texto});

/// A mensagem de [dia]. Cada lista anda uma posição por dia: a mesma mensagem
/// só volta depois de tantos dias quantas forem as da lista, e reagendar não
/// troca a do dia.
MensagemAviso mensagemDoDia(TipoAviso tipo, DateTime dia, {String treino = ''}) {
  final lista = mensagensAviso[tipo]!;
  final n = DateTime.utc(dia.year, dia.month, dia.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  final (titulo, texto) = lista[n % lista.length];
  return (titulo: titulo.replaceAll('{treino}', treino), texto: texto.replaceAll('{treino}', treino));
}

/// O tamanho das listas de academia, keiko e dos dois não é múltiplo de 7: com
/// dias fixos na semana, todas as mensagens aparecem.
const mensagensAviso = <TipoAviso, List<(String, String)>>{
  TipoAviso.academia: [
    ('💪 Hoje tem {treino}!', 'O shinai pesa só 500 g. A desculpa pesa bem mais.'),
    ('🦵 Dia de {treino}!', 'Fumikomi bonito começa no agachamento.'),
    ('☀️ Bom dia, kendoca!', '{treino} está na agenda. Seu próximo men agradece.'),
    ('🏋️ {treino} te espera!', 'Os halteres não têm kiai. Leve o seu.'),
    ('⚡ Hoje é {treino}!', 'Perna forte hoje, tobikomi mais longe amanhã.'),
    ('🎯 Missão do dia: {treino}', 'Uma série de cada vez. Até o mestre começou na primeira.'),
    ('🔥 {treino} no cardápio!', 'Força, fôlego e uma pitada de teimosia de kendoca.'),
    ('🐢 Devagar também é treino!', '{treino} hoje. O importante é aparecer.'),
    ('🧱 Mais um tijolo!', 'Com o {treino} de hoje, seu Kendo fica um pouco mais forte.'),
    ('😄 Adivinha? Tem {treino}!', 'Ninguém volta da academia arrependido de ter ido.'),
    ('🥷 Treino secreto: {treino}', 'Seus colegas de keiko vão perguntar o que mudou.'),
    ('🌱 Constância vence!', 'Hoje é dia de {treino}. Pequenos passos, grandes fumikomi.'),
    ('🎒 Garrafa, toalha e coragem!', '{treino} hoje. O bogu fica descansando em casa.'),
    ('🚀 Partiu {treino}!', 'O core de hoje segura o seu kamae de amanhã.'),
    ('⏰ O dia já começou bem!', 'Tem {treino}. Comece leve, aqueça e divirta-se.'),
    ('👣 Um passo de cada vez!', '{treino} hoje. Ashi-sabaki também se treina na academia.'),
  ],
  TipoAviso.keiko: [
    ('🥋 Hoje tem keiko!', 'Seu men está com saudade. O cheiro dele, nem tanto.'),
    ('🔥 Dia de keiko!', 'Aqueça o kiai. Os vizinhos já estão acostumados.'),
    ('⚔️ Keiko hoje!', 'Um ippon começa com um passo. O primeiro é sair de casa.'),
    ('☀️ Bom dia, kendoca!', 'Tem keiko hoje. Confira o shinai, o tenugui e o sorriso.'),
    ('👣 Fumikomi no chão!', 'Dia de keiko. O piso do dojo aguenta, pode confiar.'),
    ('😄 Keiko na agenda!', 'Hoje você vai suar, rir e talvez acertar aquele kote.'),
    ('🎯 Men, kote, do... keiko!', 'Escolha uma coisa para melhorar hoje. Só uma já vale.'),
    ('🌱 Mais um keiko, mais um passo!', 'Ninguém nasceu sabendo suburi. Todo mundo chegou lá treinando.'),
    ('🤝 Seu parceiro de treino conta com você!', 'Tem keiko hoje. Sem você, ele bate em quem?'),
    ('🧘 Respire fundo: tem keiko!', 'Mente calma, postura firme e kiai de acordar o bairro.'),
    ('🎒 Já separou o bogu?', 'Hoje tem keiko. O hakama jura que está bem dobrado.'),
    ('⚡ Dia de cruzar shinai!', 'Entre no dojo com vontade e saia com história para contar.'),
    ('🐉 Acorde o dragão!', 'Tem keiko hoje. Kiai alto, ombros soltos.'),
    ('🏯 O dojo te espera!', 'Hoje tem keiko. Chegue como estiver, saia melhor.'),
    ('🙇 Rei e bora!', 'Keiko hoje. Cumprimente, treine, agradeça e repita.'),
    ('🔁 Só mais um kirikaeshi!', 'Tem keiko hoje. Todos sabemos que nunca é só mais um.'),
  ],
  TipoAviso.academiaEKeiko: [
    ('⚔️ {treino} e keiko hoje!', 'Modo samurai ligado. Capriche no almoço.'),
    ('🔥 Dose dupla!', '{treino} e keiko no mesmo dia. Água, comida e bom humor.'),
    ('💪🥋 Hoje é dia completo!', '{treino} para o corpo, keiko para a alma.'),
    ('🐉 Dia de lenda!', '{treino} e keiko. Guarde um pouco de energia para o último kirikaeshi.'),
    ('⚡ Combo do dia!', '{treino} + keiko. Seu sofá vai sentir sua falta.'),
    ('🎯 Dois treinos, um kendoca!', '{treino} e keiko hoje. Vá no seu ritmo e aproveite.'),
    ('☀️ Bom dia, dia cheio!', 'Tem {treino} e keiko. O sono de hoje já está garantido.'),
    ('🚀 Força e kiai!', '{treino} e keiko na agenda. Hidrate-se como quem vai para o shiai.'),
    ('🍙 Reforce o lanche!', 'Hoje tem {treino} e keiko. Onigiri conta como estratégia.'),
    ('🏯 Agenda de mestre!', '{treino} e keiko hoje. Um de cada vez, os dois com vontade.'),
    ('😄 Duas chances de brilhar!', '{treino} e keiko no mesmo dia. Divirta-se em ambos.'),
  ],
  TipoAviso.shiai: [
    ('🏆 É hoje!', 'O treino já foi feito. Agora respire, confie e ippon!'),
    ('🔥 Dia de shiai!', 'Kiai alto, coração calmo. Vá lá e mostre o seu Kendo.'),
    ('⚔️ Shiai hoje!', 'Confira shinai, bogu e tasuki. O resto você já treinou.'),
    ('🎌 Chegou o grande dia!', 'Uma luta de cada vez. Estamos na torcida!'),
  ],
  TipoAviso.exame: [
    ('🎓 Hoje é o exame!', 'Postura, respiração e kiai. O caminho até aqui já é seu.'),
    ('🙇 Dia de exame!', 'Mostre o Kendo que você treina toda semana. Ele basta.'),
    ('🌟 Chegou a hora!', 'Exame hoje. Hakama alinhado, mente tranquila e bom Kendo!'),
  ],
  TipoAviso.seminario: [
    ('📚 Hoje tem seminário!', 'Leve o bogu, a curiosidade e espaço para novas ideias.'),
    ('🧠 Dia de aprender!', 'Seminário hoje. Pergunte sem medo: o sensei também já perguntou.'),
    ('🏯 Seminário hoje!', 'Volte com uma dica nova e conte para o dojo inteiro.'),
  ],
};
