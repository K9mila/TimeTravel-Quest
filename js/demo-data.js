// Учебни данни за локалното демо. Онлайн въпросът се чете от Supabase.
export const demoData = {
  "eraId": "10000000-0000-4000-8000-000000000001",
  "questId": "20000000-0000-4000-8000-000000000001",
  "artifactId": "30000000-0000-4000-8000-000000000001",
  "objects": [
    {
      "id": "papyrus",
      "icon": "📜",
      "bg": "Папирусен запис",
      "en": "Papyrus record",
      "text_bg": "В Древен Египет папирусът служи за писане. Той се прави от стъблото на растението папирус.",
      "text_en": "In ancient Egypt, papyrus was used for writing. It was made from the stem of the papyrus plant.",
      "source": "https://www.metmuseum.org/essays/papyrus-in-ancient-egypt"
    },
    {
      "id": "brush",
      "icon": "✒",
      "bg": "Тръстикова четка",
      "en": "Reed brush",
      "text_bg": "Египетските писари използват тръстикови четки и мастило. Палитра с такива инструменти се пази в музея „Метрополитън“.",
      "text_en": "Egyptian scribes used reed brushes and ink. The Metropolitan Museum preserves a palette with these tools.",
      "source": "https://www.metmuseum.org/art/collection/search/544302"
    },
    {
      "id": "ticket",
      "icon": "🎫",
      "bg": "Железопътен билет",
      "en": "Railway ticket",
      "text_bg": "Билетът е свързан с железопътния транспорт от много по-късна епоха. Железницата Стоктън–Дарлингтън е открита през 1825 г.",
      "text_en": "This ticket belongs to railway transport from a much later era. The Stockton and Darlington Railway opened in 1825.",
      "source": "https://www.hopetowndarlington.co.uk/stories/the-stockton-darlington-railway/"
    }
  ],
  "quest": {
    "id": "20000000-0000-4000-8000-000000000001",
    "era_id": "10000000-0000-4000-8000-000000000001",
    "prompt": "Кой предмет е попаднал тук по погрешка?",
    "prompt_en": "Which object does not belong here?",
    "options": [
      {
        "id": "papyrus",
        "text": "Папирусен запис",
        "text_en": "Papyrus record"
      },
      {
        "id": "brush",
        "text": "Тръстикова четка",
        "text_en": "Reed brush"
      },
      {
        "id": "ticket",
        "text": "Железопътен билет",
        "text_en": "Railway ticket"
      }
    ],
    "correct_answer": "ticket",
    "hint": "Помисли кой предмет е свързан с начин за пътуване, появил се много по-късно.",
    "hint_en": "Think about the object connected to a way of travelling that appeared much later.",
    "explanation": "Железопътният билет е от по-късна епоха. Папирусът и тръстиковата четка са свързани с работата на египетския писар.",
    "explanation_en": "The railway ticket belongs to a later era. Papyrus and the reed brush belong in an Egyptian scribe’s workshop."
  }
};
